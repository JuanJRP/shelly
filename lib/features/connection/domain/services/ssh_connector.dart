import 'dart:typed_data';

import '../../../../core/result.dart';
import '../../../hosts/domain/value_objects/proxy.dart';
import '../entities/port_forward_rule.dart';

typedef PresentedHostKey = ({String keyType, String fingerprint});

abstract interface class ShellSession {
  /// Standard output and standard error of the remote shell, interleaved as they arrive.
  Stream<List<int>> get output;

  Future<void> get done;

  /// Set when the remote shell exited on its own; null when the connection dropped.
  int? get exitCode;

  void write(List<int> data);

  void resize(int columns, int rows);

  /// Listens as [rule] says until the session closes.
  Future<Result<void>> startForward(PortForwardRule rule);

  /// Time for a request to reach the server and come back; null where the protocol cannot ask or it failed.
  Future<Duration?> ping();

  void close();
}

/// One server on the way: the first is reached directly (or through a proxy), each next one through the
/// previous, like `ssh -J`.
/// A private key in OpenSSH PEM form and, when the key has one, its `*-cert.pub` certificate.
typedef HopKey = ({String privateKey, String? certificate});

typedef SshHop = ({
  String address,
  int port,
  String username,
  List<HopKey> keys,
  Future<bool> Function(PresentedHostKey key) verifyHostKey,
  Future<String?> Function() askPassword,
});

typedef RemoteEntry = ({String name, bool isDirectory, int size, int permissions, DateTime? modified});

/// An SFTP session; paths are absolute on the server.
abstract interface class RemoteFiles {
  Future<Result<String>> home();

  Future<Result<List<RemoteEntry>>> list(String directory);

  Future<Result<void>> download(String remotePath, String localPath, {void Function(int bytes)? onProgress});

  Future<Result<void>> upload(String localPath, String remotePath, {void Function(int bytes)? onProgress});

  Future<Result<Uint8List>> read(String path);

  Future<Result<void>> write(String path, List<int> bytes);

  Future<Result<void>> rename(String from, String to);

  /// A directory is removed with everything inside it.
  Future<Result<void>> delete(String path, {required bool isDirectory});

  Future<Result<void>> makeDirectory(String path);

  Future<Result<void>> setPermissions(String path, int permissions);

  void close();
}

abstract interface class SshConnector {
  Future<Result<RemoteFiles>> openFiles({required List<SshHop> route, ProxyEndpoint? proxy});

  /// A plain Telnet session; nothing is encrypted and the server asks for the login itself.
  Future<Result<ShellSession>> telnet({
    required String address,
    required int port,
    required int columns,
    required int rows,
  });

  Future<Result<ShellSession>> connect({
    required List<SshHop> route,
    ProxyEndpoint? proxy,

    /// Private keys the last server may use through agent forwarding; empty to not forward the agent.
    List<String> forwardedAgentKeys = const [],

    /// Starts `mosh-server` on the last server and returns a Mosh session instead of the SSH shell.
    bool mosh = false,
    Map<String, String> environment = const {},
    required int columns,
    required int rows,

    /// Gets what `cat /etc/os-release || uname -s` printed on the last server; not called if it failed.
    Future<void> Function(String output)? onSystemInfo,
  });
}
