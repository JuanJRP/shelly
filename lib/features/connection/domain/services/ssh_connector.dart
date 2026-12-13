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

  void close();
}

/// One server on the way: the first is reached directly (or through a proxy), each next one through the
/// previous, like `ssh -J`.
typedef SshHop = ({
  String address,
  int port,
  String username,
  List<String> privateKeys,
  Future<bool> Function(PresentedHostKey key) verifyHostKey,
  Future<String?> Function() askPassword,
});

abstract interface class SshConnector {
  Future<Result<ShellSession>> connect({
    required List<SshHop> route,
    ProxyEndpoint? proxy,

    /// Private keys the last server may use through agent forwarding; empty to not forward the agent.
    List<String> forwardedAgentKeys = const [],

    /// Starts `mosh-server` on the last server and returns a Mosh session instead of the SSH shell.
    bool mosh = false,
    required int columns,
    required int rows,
  });
}
