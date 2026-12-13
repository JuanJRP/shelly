import '../../../core/result.dart';
import '../../vault/domain/vault_store.dart';
import '../domain/entities/known_host.dart';
import '../domain/repositories/known_host_repository.dart';

class VaultKnownHostRepository implements KnownHostRepository {
  const VaultKnownHostRepository(this._store);

  static const _collection = 'known_hosts';

  final VaultStore _store;

  static String _id(String address, int port) => '${address.toLowerCase()}:$port';

  @override
  Future<Result<KnownHost?>> find(String address, int port) async {
    switch (await _store.readCollection(_collection)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final records):
        final data = records[_id(address, port)];
        return Ok(
          data == null
              ? null
              : KnownHost(
                  address: address,
                  port: port,
                  keyType: data['keyType']! as String,
                  fingerprint: data['fingerprint']! as String,
                ),
        );
    }
  }

  @override
  Future<Result<void>> save(KnownHost knownHost) => _store.put(_collection, _id(knownHost.address, knownHost.port), {
    'keyType': knownHost.keyType,
    'fingerprint': knownHost.fingerprint,
  });
}
