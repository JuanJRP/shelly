import '../../../core/result.dart';
import '../../vault/domain/vault_store.dart';
import '../domain/entities/group.dart';
import '../domain/repositories/group_repository.dart';

class VaultGroupRepository implements GroupRepository {
  const VaultGroupRepository(this._store);

  static const _collection = 'groups';

  final VaultStore _store;

  @override
  Future<Result<List<Group>>> getAll() async => switch (await _store.readCollection(_collection)) {
    Err(:final failure) => Err(failure),
    Ok(value: final records) => Ok([
      for (final MapEntry(key: id, value: data) in records.entries)
        Group(
          id: id,
          name: data['name']! as String,
          username: data['username'] as String?,
          identityId: data['identityId'] as String?,
          startupCommand: data['startupCommand'] as String?,
        ),
    ]),
  };

  @override
  Future<Result<void>> save(Group group) => _store.put(_collection, group.id, {
    'name': group.name,
    'username': group.username,
    'identityId': group.identityId,
    'startupCommand': group.startupCommand,
  });
}
