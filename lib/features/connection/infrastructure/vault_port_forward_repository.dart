import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../hosts/domain/value_objects/hostname.dart';
import '../../hosts/domain/value_objects/port.dart';
import '../../vault/domain/vault_store.dart';
import '../domain/entities/port_forward_rule.dart';
import '../domain/repositories/port_forward_repository.dart';
import '../../../core/i18n.dart';

class VaultPortForwardRepository implements PortForwardRepository {
  const VaultPortForwardRepository(this._store);

  static const _collection = 'portForwards';

  final VaultStore _store;

  @override
  Future<Result<List<PortForwardRule>>> getAll() async {
    switch (await _store.readCollection(_collection)) {
      case Ok(value: final records):
        final rules = <PortForwardRule>[];
        for (final MapEntry(key: id, value: data) in records.entries) {
          switch (portForwardFromData(id, data)) {
            case Ok(:final value):
              rules.add(value);
            case Err(:final failure):
              return Err(failure);
          }
        }
        return Ok(rules);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<void>> save(PortForwardRule rule) => _store.put(_collection, rule.id, portForwardToData(rule));

  @override
  Future<Result<void>> delete(String id) => _store.remove(_collection, id);
}

VaultData portForwardToData(PortForwardRule rule) => {
  'hostId': rule.hostId,
  'type': rule.type.name,
  'bindAddress': rule.bindAddress,
  'bindPort': rule.bindPort.value,
  'destinationHost': rule.destinationHost?.value,
  'destinationPort': rule.destinationPort?.value,
};

Result<PortForwardRule> portForwardFromData(String id, VaultData data) {
  T? valid<T>(Result<T> result) => result is Ok<T> ? result.value : null;
  final type = ForwardType.values.asNameMap()[data['type']];
  final bindPort = valid(Port.create(data['bindPort']! as int));
  final destinationHost = data['destinationHost'] as String?;
  final destinationPort = data['destinationPort'] as int?;
  final host = destinationHost == null ? null : valid(Hostname.create(destinationHost));
  final port = destinationPort == null ? null : valid(Port.create(destinationPort));
  if (type == null ||
      bindPort == null ||
      (destinationHost != null && host == null) ||
      (destinationPort != null && port == null)) {
    return Err(StorageFailure(tr('Regla de port forwarding {0} dañada', [id])));
  }
  return Ok(
    PortForwardRule(
      id: id,
      hostId: data['hostId']! as String,
      type: type,
      bindAddress: data['bindAddress']! as String,
      bindPort: bindPort,
      destinationHost: host,
      destinationPort: port,
    ),
  );
}
