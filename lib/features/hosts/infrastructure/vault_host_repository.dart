import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../vault/domain/vault_store.dart';
import '../domain/entities/host.dart';
import '../domain/repositories/host_repository.dart';
import '../domain/value_objects/hostname.dart';
import '../domain/value_objects/port.dart';

class VaultHostRepository implements HostRepository {
  const VaultHostRepository(this._store);

  static const _collection = 'hosts';

  final VaultStore _store;

  @override
  Future<Result<List<Host>>> getAll() async {
    switch (await _store.readCollection(_collection)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final records):
        final hosts = <Host>[];
        for (final MapEntry(key: id, value: data) in records.entries) {
          switch (hostFromData(id, data)) {
            case Ok(value: final host):
              hosts.add(host);
            case Err(:final failure):
              return Err(StorageFailure('Host $id is invalid: ${failure.message}'));
          }
        }
        return Ok(hosts);
    }
  }

  @override
  Future<Result<void>> save(Host host) => _store.put(_collection, host.id, hostToData(host));

  @override
  Future<Result<void>> delete(String id) => _store.remove(_collection, id);
}

VaultData hostToData(Host host) => {
  'alias': host.alias,
  'address': host.address.value,
  'port': host.port.value,
  'protocol': host.protocol.name,
  'username': host.username,
  'identityId': host.identityId,
  'groupId': host.groupId,
  'jumpHostId': host.jumpHostId,
  'proxy': host.proxy,
  'agentForwarding': host.agentForwarding,
  'mosh': host.mosh,
  'terminalTheme': host.terminalTheme,
  'terminalFont': host.terminalFont,
  'encoding': host.encoding,
  'environment': host.environment,
  'startupCommand': host.startupCommand,
  'tags': host.tags,
  'system': host.system,
};

Result<Host> hostFromData(String id, VaultData data) {
  final Hostname address;
  final Port port;
  switch ((Hostname.create(data['address']! as String), Port.create(data['port']! as int))) {
    case (Ok(value: final a), Ok(value: final p)):
      address = a;
      port = p;
    case (Err(:final failure), _) || (_, Err(:final failure)):
      return Err(failure);
  }
  return Ok(
    Host(
      id: id,
      alias: data['alias']! as String,
      address: address,
      port: port,
      protocol: Protocol.values.byName(data['protocol']! as String),
      username: data['username'] as String?,
      identityId: data['identityId'] as String?,
      groupId: data['groupId'] as String?,
      jumpHostId: data['jumpHostId'] as String?,
      proxy: data['proxy'] as String?,
      agentForwarding: data['agentForwarding'] as bool? ?? false,
      mosh: data['mosh'] as bool? ?? false,
      terminalTheme: data['terminalTheme'] as String?,
      terminalFont: data['terminalFont'] as String?,
      encoding: data['encoding'] as String?,
      environment: (data['environment'] as Map<String, Object?>?)?.cast<String, String>() ?? const {},
      startupCommand: data['startupCommand'] as String?,
      tags: (data['tags']! as List<Object?>).cast<String>(),
      system: data['system'] as String?,
    ),
  );
}
