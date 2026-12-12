import 'vault_store.dart';

/// Record by record, the newest change wins. On a tie a deletion wins, so a record deleted on one device
/// and saved at the same millisecond on another does not come back.
VaultSnapshot mergeSnapshots(VaultSnapshot local, VaultSnapshot incoming) {
  final merged = {
    for (final entry in local.entries) entry.key: {...entry.value},
  };
  for (final MapEntry(key: collection, value: records) in incoming.entries) {
    final target = merged[collection] ??= {};
    for (final MapEntry(key: id, value: theirs) in records.entries) {
      final ours = target[id];
      if (ours == null || _wins(theirs, over: ours)) target[id] = theirs;
    }
  }
  return merged;
}

bool _wins(VaultRecord candidate, {required VaultRecord over}) {
  final a = candidate['updatedAt']! as int;
  final b = over['updatedAt']! as int;
  if (a != b) return a > b;
  return candidate['deleted'] == true && over['deleted'] != true;
}
