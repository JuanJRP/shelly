import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../hosts/domain/value_objects/proxy.dart';
import '../domain/entities/port_forward_rule.dart';
import '../domain/services/ssh_connector.dart';
import 'proxy_socket.dart';

class DartSsh2Connector implements SshConnector {
  const DartSsh2Connector();

  static const _connectTimeout = Duration(seconds: 10);

  @override
  Future<Result<ShellSession>> connect({
    required List<SshHop> route,
    ProxyEndpoint? proxy,
    List<String> forwardedAgentKeys = const [],
    required int columns,
    required int rows,
  }) async {
    final clients = <SSHClient>[];
    void closeAll() {
      for (final client in clients.reversed) {
        client.close();
      }
    }

    var userCancelled = false;
    var current = route.first;
    try {
      SSHSocket socket = proxy == null
          ? await SSHSocket.connect(current.address, current.port, timeout: _connectTimeout)
          : await ProxySocket.connect(proxy, current.address, current.port, timeout: _connectTimeout);

      for (final (index, hop) in route.indexed) {
        current = hop;
        if (index > 0) socket = await clients.last.forwardLocal(hop.address, hop.port);
        final client = SSHClient(
          socket,
          username: hop.username,
          identities: [for (final pem in hop.privateKeys) ...SSHKeyPair.fromPem(pem)],
          agentHandler: index == route.length - 1 && forwardedAgentKeys.isNotEmpty
              ? SSHKeyPairAgent([for (final pem in forwardedAgentKeys) ...SSHKeyPair.fromPem(pem)])
              : null,
          onVerifyHostKeyBlob: (_, fingerprint, hostKey) async {
            final accepted = await hop.verifyHostKey((
              keyType: SSHHostKey.getType(hostKey),
              fingerprint: utf8.decode(fingerprint),
            ));
            userCancelled = !accepted;
            return accepted;
          },
          onPasswordRequest: () async {
            final password = await hop.askPassword();
            if (password == null) userCancelled = true;
            return password;
          },
        );
        clients.add(client);
        await client.authenticated;
      }

      final session = await clients.last.shell(
        pty: SSHPtyConfig(type: 'xterm-256color', width: columns, height: rows),
      );
      return Ok(_DartSsh2Shell(clients, session));
    } on SSHKeyDecodeError {
      closeAll();
      return const Err(ConnectionFailure('La clave guardada no se pudo leer'));
    } on SSHError catch (e) {
      closeAll();
      if (userCancelled) return const Err(CancelledFailure());
      final where = route.length > 1 ? ' (${current.address})' : '';
      return Err(
        ConnectionFailure(switch (e) {
          SSHAuthFailError() => 'El servidor rechazó la clave y la contraseña$where',
          SSHHostkeyError() => 'La clave del servidor no es válida$where',
          SSHChannelOpenError() => 'El salto no pudo abrir la conexión a ${current.address}:${current.port}',
          _ => '$e',
        }),
      );
    } on ProxyException catch (e) {
      closeAll();
      return Err(ConnectionFailure('Proxy: ${e.message}'));
    } on SocketException catch (e) {
      closeAll();
      final target = proxy == null ? '${current.address}:${current.port}' : 'el proxy ${proxy.host}:${proxy.port}';
      return Err(ConnectionFailure('No se pudo conectar a $target (${e.osError?.message ?? e.message})'));
    } on TimeoutException {
      closeAll();
      return Err(ConnectionFailure('${current.address}:${current.port} no respondió'));
    }
  }
}

class _DartSsh2Shell implements ShellSession {
  _DartSsh2Shell(this._clients, this._session) {
    var open = 2;
    void finish() {
      if (--open == 0) _output.close();
    }

    _session.stdout.listen(_output.add, onDone: finish, onError: _output.addError);
    _session.stderr.listen(_output.add, onDone: finish, onError: _output.addError);
  }

  final List<SSHClient> _clients;
  final SSHSession _session;
  final _output = StreamController<List<int>>();
  final _forwardClosers = <Future<void> Function()>[];

  @override
  Stream<List<int>> get output => _output.stream;

  @override
  Future<void> get done => _session.done;

  @override
  int? get exitCode => _session.exitCode;

  @override
  void write(List<int> data) => _session.write(Uint8List.fromList(data));

  @override
  void resize(int columns, int rows) => _session.resizeTerminal(columns, rows);

  @override
  Future<Result<void>> startForward(PortForwardRule rule) async {
    final client = _clients.last;
    final bindPort = rule.bindPort.value;
    try {
      switch (rule.type) {
        case ForwardType.local:
          final server = await ServerSocket.bind(rule.bindAddress, bindPort);
          _forwardClosers.add(server.close);
          server.listen((socket) async {
            try {
              _join(socket, await client.forwardLocal(rule.destinationHost!.value, rule.destinationPort!.value));
            } on SSHError {
              socket.destroy();
            }
          });
        case ForwardType.remote:
          final forward = await client.forwardRemote(host: rule.bindAddress, port: bindPort);
          if (forward == null) {
            return Err(ConnectionFailure('El servidor no dejó escuchar en el puerto $bindPort'));
          }
          _forwardClosers.add(() async => forward.close());
          forward.connections.listen((channel) async {
            try {
              final socket = await Socket.connect(
                rule.destinationHost!.value,
                rule.destinationPort!.value,
                timeout: const Duration(seconds: 10),
              );
              _join(socket, channel);
            } on SocketException {
              channel.destroy();
            }
          });
        case ForwardType.dynamic:
          final forward = await client.forwardDynamic(bindHost: rule.bindAddress, bindPort: bindPort);
          _forwardClosers.add(forward.close);
      }
      return const Ok(null);
    } on SocketException catch (e) {
      return Err(ConnectionFailure('No se pudo abrir el puerto $bindPort (${e.osError?.message ?? e.message})'));
    } on SSHError catch (e) {
      return Err(ConnectionFailure('$e'));
    }
  }

  static void _join(Socket socket, SSHSocket channel) {
    unawaited(socket.addStream(channel.stream).then((_) => socket.close(), onError: (_) => socket.destroy()));
    unawaited(channel.sink.addStream(socket).then((_) => channel.close(), onError: (_) => channel.destroy()));
  }

  @override
  void close() {
    for (final closeForward in _forwardClosers) {
      unawaited(closeForward().catchError((_) {}));
    }
    _session.close();
    for (final client in _clients.reversed) {
      client.close();
    }
  }
}
