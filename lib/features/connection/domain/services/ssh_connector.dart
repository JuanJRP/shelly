import '../../../../core/result.dart';

typedef PresentedHostKey = ({String keyType, String fingerprint});

abstract interface class ShellSession {
  /// Standard output and standard error of the remote shell, interleaved as they arrive.
  Stream<List<int>> get output;

  Future<void> get done;

  /// Set when the remote shell exited on its own; null when the connection dropped.
  int? get exitCode;

  void write(List<int> data);

  void resize(int columns, int rows);

  void close();
}

abstract interface class SshConnector {
  Future<Result<ShellSession>> connect({
    required String address,
    required int port,
    required String username,
    required List<String> privateKeys,
    required int columns,
    required int rows,
    required Future<bool> Function(PresentedHostKey key) verifyHostKey,
    required Future<String?> Function() askPassword,
  });
}
