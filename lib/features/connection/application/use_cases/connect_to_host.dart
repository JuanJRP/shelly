import '../../../../core/result.dart';
import '../../../hosts/domain/entities/host.dart';
import '../../domain/entities/known_host.dart';
import '../../domain/repositories/known_host_repository.dart';
import '../../domain/services/ssh_connector.dart';

typedef HostKeyPrompt = ({PresentedHostKey presented, String? previousFingerprint});

class ConnectToHost {
  const ConnectToHost(this._connector, this._knownHosts);

  final SshConnector _connector;
  final KnownHostRepository _knownHosts;

  /// [confirmHostKey] is asked only when the server's key is new or differs from the remembered one;
  /// a confirmed key replaces whatever was remembered for that address and port.
  Future<Result<ShellSession>> call(
    Host host, {
    required String username,
    required int columns,
    required int rows,
    required Future<bool> Function(HostKeyPrompt prompt) confirmHostKey,
    required Future<String?> Function() askPassword,
  }) {
    final address = host.address.value;
    final port = host.port.value;

    Future<bool> verifyHostKey(PresentedHostKey presented) async {
      final known = switch (await _knownHosts.find(address, port)) {
        Ok(:final value) => value,
        Err() => null,
      };
      if (known?.fingerprint == presented.fingerprint) return true;
      if (!await confirmHostKey((presented: presented, previousFingerprint: known?.fingerprint))) return false;
      await _knownHosts.save(
        KnownHost(address: address, port: port, keyType: presented.keyType, fingerprint: presented.fingerprint),
      );
      return true;
    }

    return _connector.connect(
      address: address,
      port: port,
      username: username,
      columns: columns,
      rows: rows,
      verifyHostKey: verifyHostKey,
      askPassword: askPassword,
    );
  }
}
