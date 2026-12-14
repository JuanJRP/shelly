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
import 'mosh/mosh_session.dart';
import 'proxy_socket.dart';
import 'sftp_files.dart';
import 'telnet/telnet_session.dart';
import '../../../core/i18n.dart';

class DartSsh2Connector implements SshConnector {
  const DartSsh2Connector();

  static const _connectTimeout = Duration(seconds: 10);

  @override
  Future<Result<ShellSession>> connect({
    required List<SshHop> route,
    ProxyEndpoint? proxy,
    List<String> forwardedAgentKeys = const [],
    bool mosh = false,
    Map<String, String> environment = const {},
    required int columns,
    required int rows,
    Future<void> Function(String output)? onSystemInfo,
  }) => _open(route, proxy, forwardedAgentKeys, (clients) async {
    // Read after the session is up: some devices allow a single channel and it has to be the session's.
    if (mosh) {
      final moshSession = await _startMosh(clients.last, route.last.address, environment, columns, rows);
      if (onSystemInfo != null) await _readSystemInfo(clients.last, onSystemInfo);
      for (final client in clients.reversed) {
        unawaited(client.close());
      }
      return moshSession;
    }
    final session = await clients.last.shell(
      pty: SSHPtyConfig(type: 'xterm-256color', width: columns, height: rows),
      environment: environment,
    );
    if (onSystemInfo != null) unawaited(_readSystemInfo(clients.last, onSystemInfo));
    return _DartSsh2Shell(clients, session);
  });

  @override
  Future<Result<RemoteFiles>> openFiles({required List<SshHop> route, ProxyEndpoint? proxy}) =>
      _open(route, proxy, const [], (clients) async => SftpFiles(clients, await clients.last.sftp()));

  @override
  Future<Result<ShellSession>> telnet({
    required String address,
    required int port,
    required int columns,
    required int rows,
  }) => TelnetSession.connect(address, port, columns: columns, rows: rows);

  /// Logs in to every server of [route] in turn, then hands the clients to [use].
  Future<Result<T>> _open<T>(
    List<SshHop> route,
    ProxyEndpoint? proxy,
    List<String> forwardedAgentKeys,
    Future<T> Function(List<SSHClient> clients) use,
  ) async {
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
          identities: [for (final key in hop.keys) ..._identities(key)],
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

      return Ok(await use(clients));
    } on SSHKeyDecodeError {
      closeAll();
      return Err(ConnectionFailure(tr('La clave guardada no se pudo leer')));
    } on SSHError catch (e) {
      closeAll();
      if (userCancelled) return const Err(CancelledFailure());
      final where = route.length > 1 ? ' (${current.address})' : '';
      return Err(
        ConnectionFailure(switch (e) {
          SSHAuthFailError() => tr('El servidor rechazó la clave y la contraseña{0}', [where]),
          SSHHostkeyError() => tr('La clave del servidor no es válida{0}', [where]),
          SSHChannelOpenError() => tr('El salto no pudo abrir la conexión a {0}:{1}', [current.address, current.port]),
          _ => '$e',
        }),
      );
    } on SftpError catch (e) {
      closeAll();
      return Err(ConnectionFailure('SFTP: $e'));
    } on MoshException catch (e) {
      closeAll();
      return Err(ConnectionFailure(e.message));
    } on ProxyException catch (e) {
      closeAll();
      return Err(ConnectionFailure(tr('Proxy: {0}', [e.message])));
    } on SocketException catch (e) {
      closeAll();
      final target = proxy == null
          ? '${current.address}:${current.port}'
          : tr('el proxy {0}:{1}', [proxy.host, proxy.port]);
      return Err(ConnectionFailure(tr('No se pudo conectar a {0} ({1})', [target, e.osError?.message ?? e.message])));
    } on TimeoutException {
      closeAll();
      return Err(ConnectionFailure(tr('{0}:{1} no respondió', [current.address, current.port])));
    }
  }
}

Future<void> _readSystemInfo(SSHClient client, Future<void> Function(String output) onSystemInfo) async {
  try {
    final output = await client
        .run('cat /etc/os-release 2>/dev/null || uname -s', stderr: false)
        .timeout(const Duration(seconds: 5));
    await onSystemInfo(utf8.decode(output, allowMalformed: true));
  } on Object {
    // Knowing the system only changes the logo in the host list.
  }
}

final _moshConnect = RegExp(r'MOSH CONNECT (\d+) ([A-Za-z0-9/+]{22})');

/// Runs `mosh-server` over the SSH login, as the `mosh` script does, and connects to the port it prints.
Future<MoshSession> _startMosh(
  SSHClient client,
  String address,
  Map<String, String> environment,
  int columns,
  int rows,
) async {
  final variables = {
    'LANG': 'en_US.UTF-8',
    ...environment,
  }.entries.map((variable) => "-l '${variable.key}=${variable.value.replaceAll("'", r"'\''")}'").join(' ');
  final server = await client.execute('mosh-server new -s -c 256 $variables');
  final printed = StringBuffer();
  void collect(Uint8List bytes) => printed.write(utf8.decode(bytes, allowMalformed: true));
  final stdout = server.stdout.listen(collect);
  final stderr = server.stderr.listen(collect);
  try {
    await server.done.timeout(const Duration(seconds: 15));
  } on TimeoutException {
    throw MoshException(tr('mosh-server no terminó de arrancar'));
  } finally {
    await stdout.cancel();
    await stderr.cancel();
  }
  final match = _moshConnect.firstMatch(printed.toString());
  if (match == null) {
    final output = printed.toString().trim();
    throw MoshException(
      server.exitCode == 127 || output.contains('not found')
          ? tr('mosh-server no está instalado en el servidor')
          : tr('mosh-server falló: {0}', [output.split('\n').first]),
    );
  }
  final addresses = await InternetAddress.lookup(address);
  return MoshSession.connect(addresses.first, int.parse(match[1]!), match[2]!, columns: columns, rows: rows);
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
  Future<Duration?> ping() async {
    final watch = Stopwatch()..start();
    try {
      await _clients.last.ping().timeout(const Duration(seconds: 5));
      return watch.elapsed;
    } on Object {
      return null;
    }
  }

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
            return Err(ConnectionFailure(tr('El servidor no dejó escuchar en el puerto {0}', [bindPort])));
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
      return Err(
        ConnectionFailure(tr('No se pudo abrir el puerto {0} ({1})', [bindPort, e.osError?.message ?? e.message])),
      );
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

/// The certificate first, as OpenSSH does, then the bare key for servers that do not trust the signer. A
/// certificate that does not match its key is left out rather than failing the connection.
List<SSHIdentity> _identities(HopKey key) {
  final pairs = SSHKeyPair.fromPem(key.privateKey);
  final certificate = key.certificate;
  if (certificate == null) return pairs;
  return [
    for (final pair in pairs) ...[?_certified(pair, certificate), pair],
  ];
}

SSHIdentity? _certified(SSHKeyPair pair, String certificate) {
  try {
    return SSHCertificateIdentity.fromText(pair, certificate);
  } on SSHKeyDecodeError {
    return null;
  }
}
