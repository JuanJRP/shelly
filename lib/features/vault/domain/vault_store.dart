import '../../../core/result.dart';

typedef VaultData = Map<String, Object?>;

/// `{updatedAt, deleted, data}`; `data` is absent on deleted records.
typedef VaultRecord = Map<String, Object?>;

typedef VaultSnapshot = Map<String, Map<String, VaultRecord>>;

abstract interface class VaultStore {
  Future<Result<Map<String, VaultData>>> readCollection(String collection);

  Future<Result<void>> put(String collection, String id, VaultData data);

  Future<Result<void>> remove(String collection, String id);

  /// Merges [incoming] into the local records and returns the result, tombstones included.
  Future<Result<VaultSnapshot>> mergeIn(VaultSnapshot incoming);
}
