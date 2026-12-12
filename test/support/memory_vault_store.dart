import 'package:shelly/core/result.dart';
import 'package:shelly/features/vault/domain/merge.dart';
import 'package:shelly/features/vault/domain/vault_store.dart';

class MemoryVaultStore implements VaultStore {
  MemoryVaultStore({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  VaultSnapshot records = {};

  Map<String, Map<String, VaultData>> get collections => {
    for (final MapEntry(:key, :value) in records.entries)
      key: {
        for (final record in value.entries)
          if (record.value['deleted'] != true) record.key: record.value['data']! as VaultData,
      },
  };

  @override
  Future<Result<Map<String, VaultData>>> readCollection(String collection) async => Ok({...?collections[collection]});

  @override
  Future<Result<void>> put(String collection, String id, VaultData data) async {
    (records[collection] ??= {})[id] = {'updatedAt': _now(), 'deleted': false, 'data': data};
    return const Ok(null);
  }

  @override
  Future<Result<void>> remove(String collection, String id) async {
    (records[collection] ??= {})[id] = {'updatedAt': _now(), 'deleted': true};
    return const Ok(null);
  }

  @override
  Future<Result<VaultSnapshot>> mergeIn(VaultSnapshot incoming) async =>
      Ok(records = mergeSnapshots(records, incoming));

  int _now() => _clock().millisecondsSinceEpoch;
}

T okValue<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => throw StateError('Expected Ok, got $failure'),
};
