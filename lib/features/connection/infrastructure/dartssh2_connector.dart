import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../domain/services/ssh_connector.dart';

class DartSsh2Connector implements SshConnector {
  const DartSsh2Connector();

  static const _connectTimeout = Duration(seconds: 10);

  @override
  Future<Result<ShellSession>> connect({
    required String address,
    required int port,
    required String username,
    required List<String> privateKeys,
    required int columns,
    required int rows,
    required Future<bool> Function(PresentedHostKey key) verifyHostKey,
    required Future<String?> Function() askPassword,
  }) async {
    final List<SSHKeyPair> identities;
    try {
      identities = [for (final pem in privateKeys) ...SSHKeyPair.fromPem(pem)];
    } on SSHKeyDecodeError {
      return const Err(ConnectionFailure('La clave guardada no se pudo leer'));
    }

    final SSHSocket socket;
    try {
      socket = await SSHSocket.connect(address, port, timeout: _connectTimeout);
    } on SocketException catch (e) {
      return Err(ConnectionFailure('No se pudo conectar a $address:$port (${e.osError?.message ?? e.message})'));
    } on TimeoutException {
      return Err(ConnectionFailure('$address:$port no respondió'));
    }

    var userCancelled = false;
    final client = SSHClient(
      socket,
      username: username,
      identities: identities,
      onVerifyHostKeyBlob: (_, fingerprint, hostKey) async {
        final accepted = await verifyHostKey((
          keyType: SSHHostKey.getType(hostKey),
          fingerprint: utf8.decode(fingerprint),
        ));
        userCancelled = !accepted;
        return accepted;
      },
      onPasswordRequest: () async {
        final password = await askPassword();
        if (password == null) userCancelled = true;
        return password;
      },
    );

    try {
      await client.authenticated;
      final session = await client.shell(
        pty: SSHPtyConfig(type: 'xterm-256color', width: columns, height: rows),
      );
      return Ok(_DartSsh2Shell(client, session));
    } on SSHError catch (e) {
      unawaited(client.close());
      if (userCancelled) return const Err(CancelledFailure());
      return Err(
        ConnectionFailure(switch (e) {
          SSHAuthFailError() => 'El servidor rechazó la clave y la contraseña',
          SSHHostkeyError() => 'La clave del servidor no es válida',
          _ => '$e',
        }),
      );
    } on SocketException catch (e) {
      unawaited(client.close());
      return Err(ConnectionFailure('Se perdió la conexión (${e.message})'));
    }
  }
}

class _DartSsh2Shell implements ShellSession {
  _DartSsh2Shell(this._client, this._session) {
    var open = 2;
    void finish() {
      if (--open == 0) _output.close();
    }

    _session.stdout.listen(_output.add, onDone: finish, onError: _output.addError);
    _session.stderr.listen(_output.add, onDone: finish, onError: _output.addError);
  }

  final SSHClient _client;
  final SSHSession _session;
  final _output = StreamController<List<int>>();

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
  void close() {
    _session.close();
    _client.close();
  }
}
