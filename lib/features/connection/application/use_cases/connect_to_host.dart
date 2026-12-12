import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../hosts/domain/entities/host.dart';
import '../../../keys/domain/entities/identity.dart';
import '../../../keys/domain/entities/ssh_key.dart';
import '../../../keys/domain/repositories/identity_repository.dart';
import '../../../keys/domain/repositories/ssh_key_repository.dart';
import '../../domain/entities/known_host.dart';
import '../../domain/repositories/known_host_repository.dart';
import '../../domain/services/ssh_connector.dart';

typedef HostKeyPrompt = ({PresentedHostKey presented, String? previousFingerprint});

class ConnectToHost {
  const ConnectToHost(this._connector, this._knownHosts, this._identities, this._keys);

  final SshConnector _connector;
  final KnownHostRepository _knownHosts;
  final IdentityRepository _identities;
  final SshKeyRepository _keys;

  /// The username comes from the host, then its identity, then [askUsername]. The identity's key is offered
  /// first; its saved password is tried once and after that [askPassword] is asked.
  /// [confirmHostKey] is asked only when the server's key is new or differs from the remembered one;
  /// a confirmed key replaces whatever was remembered for that address and port.
  Future<Result<ShellSession>> call(
    Host host, {
    required int columns,
    required int rows,
    required Future<String?> Function() askUsername,
    required Future<bool> Function(HostKeyPrompt prompt) confirmHostKey,
    required Future<String?> Function(String target) askPassword,
  }) async {
    final address = host.address.value;
    final port = host.port.value;

    final Identity? identity;
    final SshKey? key;
    switch ((await _identities.getAll(), await _keys.getAll())) {
      case (Ok(value: final identities), Ok(value: final keys)):
        identity = identities.where((i) => i.id == host.identityId).firstOrNull;
        key = keys.where((k) => k.id == identity?.keyId).firstOrNull;
      case (Err(:final failure), _) || (_, Err(:final failure)):
        return Err(failure);
    }

    final username = (host.username ?? identity?.username ?? await askUsername())?.trim();
    if (username == null || username.isEmpty) return const Err(CancelledFailure());

    var savedPassword = identity?.password;
    Future<String?> password() async {
      if (savedPassword case final saved?) {
        savedPassword = null;
        return saved;
      }
      return askPassword('$username@$address');
    }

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
      privateKeys: [?key?.privateKey],
      columns: columns,
      rows: rows,
      verifyHostKey: verifyHostKey,
      askPassword: password,
    );
  }
}
