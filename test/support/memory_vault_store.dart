import 'package:shelly/core/result.dart';
import 'package:shelly/features/vault/domain/vault_store.dart';

class MemoryVaultStore implements VaultStore {
  final collections = <String, Map<String, VaultData>>{};

  @override
  Future<Result<Map<String, VaultData>>> readCollection(String collection) async => Ok({...?collections[collection]});

  @override
  Future<Result<void>> put(String collection, String id, VaultData data) async {
    (collections[collection] ??= {})[id] = data;
    return const Ok(null);
  }

  @override
  Future<Result<void>> remove(String collection, String id) async {
    collections[collection]?.remove(id);
    return const Ok(null);
  }
}

T okValue<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => throw StateError('Expected Ok, got $failure'),
};
