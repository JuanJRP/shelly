import '../../../core/result.dart';
import '../../vault/domain/vault_store.dart';
import '../domain/entities/identity.dart';
import '../domain/entities/ssh_key.dart';
import '../domain/repositories/identity_repository.dart';
import '../domain/repositories/ssh_key_repository.dart';

class VaultSshKeyRepository implements SshKeyRepository {
  const VaultSshKeyRepository(this._store);

  static const _collection = 'keys';

  final VaultStore _store;

  @override
  Future<Result<List<SshKey>>> getAll() async => switch (await _store.readCollection(_collection)) {
    Err(:final failure) => Err(failure),
    Ok(value: final records) => Ok([
      for (final MapEntry(key: id, value: data) in records.entries)
        SshKey(
          id: id,
          name: data['name']! as String,
          type: KeyType.values.byName(data['type']! as String),
          publicKey: data['publicKey']! as String,
          privateKey: data['privateKey']! as String,
          fingerprint: data['fingerprint']! as String,
          inAgent: data['inAgent'] as bool? ?? false,
          certificate: data['certificate'] as String?,
        ),
    ]),
  };

  @override
  Future<Result<void>> save(SshKey key) => _store.put(_collection, key.id, {
    'name': key.name,
    'type': key.type.name,
    'publicKey': key.publicKey,
    'privateKey': key.privateKey,
    'fingerprint': key.fingerprint,
    'inAgent': key.inAgent,
    'certificate': ?key.certificate,
  });

  @override
  Future<Result<void>> delete(String id) => _store.remove(_collection, id);
}

class VaultIdentityRepository implements IdentityRepository {
  const VaultIdentityRepository(this._store);

  static const _collection = 'identities';

  final VaultStore _store;

  @override
  Future<Result<List<Identity>>> getAll() async => switch (await _store.readCollection(_collection)) {
    Err(:final failure) => Err(failure),
    Ok(value: final records) => Ok([
      for (final MapEntry(key: id, value: data) in records.entries)
        Identity(
          id: id,
          name: data['name']! as String,
          username: data['username']! as String,
          keyId: data['keyId'] as String?,
          password: data['password'] as String?,
        ),
    ]),
  };

  @override
  Future<Result<void>> save(Identity identity) => _store.put(_collection, identity.id, {
    'name': identity.name,
    'username': identity.username,
    'keyId': identity.keyId,
    'password': identity.password,
  });

  @override
  Future<Result<void>> delete(String id) => _store.remove(_collection, id);
}
