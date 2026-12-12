import '../../../core/result.dart';

typedef VaultData = Map<String, Object?>;

abstract interface class VaultStore {
  Future<Result<Map<String, VaultData>>> readCollection(String collection);

  Future<Result<void>> put(String collection, String id, VaultData data);

  Future<Result<void>> remove(String collection, String id);
}
