import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../hosts/domain/entities/group.dart';
import '../../../hosts/domain/entities/host.dart';
import '../../../hosts/domain/host_system.dart';
import '../../../hosts/domain/repositories/group_repository.dart';
import '../../../hosts/domain/repositories/host_repository.dart';
import '../../../hosts/domain/value_objects/proxy.dart';
import '../../../keys/domain/entities/identity.dart';
import '../../../keys/domain/entities/ssh_key.dart';
import '../../../keys/domain/repositories/identity_repository.dart';
import '../../../keys/domain/repositories/ssh_key_repository.dart';
import '../../domain/entities/known_host.dart';
import '../../domain/repositories/known_host_repository.dart';
import '../../domain/services/ssh_connector.dart';
import '../../../../core/i18n.dart';

typedef HostKeyPrompt = ({PresentedHostKey presented, String? previousFingerprint});

class ConnectToHost {
  const ConnectToHost(
    this._connector,
    this._knownHosts,
    this._identities,
    this._keys,
    this._hosts,
    this._groups, {
    this._onHostUpdated,
  });

  static const _maxJumps = 5;

  final SshConnector _connector;
  final KnownHostRepository _knownHosts;
  final IdentityRepository _identities;
  final SshKeyRepository _keys;
  final HostRepository _hosts;
  final GroupRepository _groups;

  /// Called after the system seen on connecting is saved, so the host list reloads.
  final void Function()? _onHostUpdated;

  /// Connects to [host], through its jump hosts first when it has them (each one's own jump host too).
  /// For every server the username comes from the host, then its identity, then [askUsername]. The identity's
  /// key is offered first, then the keys in the agent; its saved password is tried once and after that
  /// [askPassword] is asked. With agent forwarding the last server gets the agent's keys, or the identity's
  /// key when the agent is empty.
  /// [confirmHostKey] is asked only when a server's key is new or differs from the remembered one; a confirmed
  /// key replaces whatever was remembered for that address and port. The proxy of the first server is used.
  Future<Result<ShellSession>> call(
    Host host, {
    required int columns,
    required int rows,
    required Future<String?> Function(String hostAlias) askUsername,
    required Future<bool> Function(String hostAlias, HostKeyPrompt prompt) confirmHostKey,
    required Future<String?> Function(String target) askPassword,
  }) => host.protocol == Protocol.telnet
      ? _connector.telnet(address: host.address.value, port: host.port.value, columns: columns, rows: rows)
      : _connect(
          host,
          askUsername,
          confirmHostKey,
          askPassword,
          (route, proxy, forwardedAgentKeys) => _connector.connect(
            route: route,
            proxy: proxy,
            forwardedAgentKeys: forwardedAgentKeys,
            mosh: host.mosh,
            environment: host.environment,
            columns: columns,
            rows: rows,
            onSystemInfo: (output) => _rememberSystem(host.id, output),
          ),
        );

  /// Saves it on the stored host rather than [call]'s copy, which may carry its group's values or be stale.
  Future<void> _rememberSystem(String hostId, String output) async {
    final system = systemFromInfo(output);
    if (system == null) return;
    if (await _hosts.getAll() case Ok(value: final hosts)) {
      final stored = hosts.where((h) => h.id == hostId).firstOrNull;
      if (stored == null || stored.system == system) return;
      if (await _hosts.save(stored.copyWith(system: system)) is Ok) _onHostUpdated?.call();
    }
  }

  /// An SFTP session to [host], logging in the same way as [call]; Mosh does not apply.
  Future<Result<RemoteFiles>> files(
    Host host, {
    required Future<String?> Function(String hostAlias) askUsername,
    required Future<bool> Function(String hostAlias, HostKeyPrompt prompt) confirmHostKey,
    required Future<String?> Function(String target) askPassword,
  }) async => host.protocol == Protocol.telnet
      ? Err(ConnectionFailure(tr('Telnet no tiene transferencia de archivos')))
      : _connect(
          host,
          askUsername,
          confirmHostKey,
          askPassword,
          (route, proxy, _) => _connector.openFiles(route: route, proxy: proxy),
        );

  Future<Result<T>> _connect<T>(
    Host host,
    Future<String?> Function(String hostAlias) askUsername,
    Future<bool> Function(String hostAlias, HostKeyPrompt prompt) confirmHostKey,
    Future<String?> Function(String target) askPassword,
    Future<Result<T>> Function(List<SshHop> route, ProxyEndpoint? proxy, List<String> forwardedAgentKeys) open,
  ) async {
    final List<Identity> identities;
    final List<SshKey> keys;
    switch ((await _identities.getAll(), await _keys.getAll())) {
      case (Ok(value: final i), Ok(value: final k)):
        identities = i;
        keys = k;
      case (Err(:final failure), _) || (_, Err(:final failure)):
        return Err(failure);
    }

    final List<Host> chain;
    switch (await _chainTo(host)) {
      case Ok(:final value):
        chain = value;
      case Err(:final failure):
        return Err(failure);
    }

    final agentKeys = [
      for (final key in keys)
        if (key.inAgent) key,
    ];
    final route = <SshHop>[];
    SshKey? targetKey;
    for (final hop in chain) {
      final identity = identities.where((i) => i.id == hop.identityId).firstOrNull;
      final key = keys.where((k) => k.id == identity?.keyId).firstOrNull;
      final username = (hop.username ?? identity?.username ?? await askUsername(hop.alias))?.trim();
      if (username == null || username.isEmpty) return const Err(CancelledFailure());
      route.add(
        _hop(
          hop,
          username,
          [?key, ...agentKeys.where((k) => k.id != key?.id)],
          identity?.password,
          confirmHostKey,
          askPassword,
        ),
      );
      targetKey = key;
    }
    final forwardedAgent = !host.agentForwarding
        ? const <SshKey>[]
        : agentKeys.isEmpty
        ? [?targetKey]
        : agentKeys;

    final proxyUrl = chain.first.proxy;
    final proxy = proxyUrl == null ? null : parseProxy(proxyUrl);
    if (proxyUrl != null && proxy == null) {
      return Err(ValidationFailure(tr('El proxy de {0} no es válido', [chain.first.alias])));
    }
    return open(route, proxy, [for (final key in forwardedAgent) key.privateKey]);
  }

  /// Jump hosts outermost first, ending with [host]; each with its group's defaults applied.
  Future<Result<List<Host>>> _chainTo(Host host) async {
    if (host.jumpHostId == null) return Ok([host]);
    final List<Host> hosts;
    final List<Group> groups;
    switch ((await _hosts.getAll(), await _groups.getAll())) {
      case (Ok(value: final h), Ok(value: final g)):
        hosts = h;
        groups = g;
      case (Err(:final failure), _) || (_, Err(:final failure)):
        return Err(failure);
    }
    final chain = [host];
    final seen = {host.id};
    for (var jumpId = host.jumpHostId; jumpId != null; jumpId = chain.first.jumpHostId) {
      final jump = hosts.where((h) => h.id == jumpId).firstOrNull;
      if (jump == null) return Err(ConnectionFailure(tr('El host de salto de {0} ya no existe', [chain.first.alias])));
      if (!seen.add(jump.id) || chain.length > _maxJumps) {
        return Err(ConnectionFailure(tr('Los hosts de salto forman un ciclo')));
      }
      chain.insert(0, withGroupDefaults(jump, groups.where((g) => g.id == jump.groupId).firstOrNull));
    }
    return Ok(chain);
  }

  SshHop _hop(
    Host host,
    String username,
    List<SshKey> keys,
    String? savedPassword,
    Future<bool> Function(String hostAlias, HostKeyPrompt prompt) confirmHostKey,
    Future<String?> Function(String target) askPassword,
  ) {
    final address = host.address.value;
    final port = host.port.value;
    var unusedPassword = savedPassword;
    return (
      address: address,
      port: port,
      username: username,
      keys: [for (final key in keys) (privateKey: key.privateKey, certificate: key.certificate)],
      askPassword: () async {
        if (unusedPassword case final saved?) {
          unusedPassword = null;
          return saved;
        }
        return askPassword('$username@$address');
      },
      verifyHostKey: (presented) async {
        final known = switch (await _knownHosts.find(address, port)) {
          Ok(:final value) => value,
          Err() => null,
        };
        if (known?.fingerprint == presented.fingerprint) return true;
        if (!await confirmHostKey(host.alias, (presented: presented, previousFingerprint: known?.fingerprint))) {
          return false;
        }
        await _knownHosts.save(
          KnownHost(address: address, port: port, keyType: presented.keyType, fingerprint: presented.fingerprint),
        );
        return true;
      },
    );
  }
}
