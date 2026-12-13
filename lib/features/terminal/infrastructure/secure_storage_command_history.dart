import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/command_history.dart';

/// Device-local: commands can hold paths and names nobody wants synced.
class SecureStorageCommandHistory implements CommandHistoryStore {
  const SecureStorageCommandHistory([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  @override
  Future<List<String>> load(String hostId) async {
    final saved = await _storage.read(key: 'history_$hostId');
    return saved == null ? const [] : (jsonDecode(saved) as List<Object?>).cast<String>();
  }

  @override
  Future<void> save(String hostId, List<String> history) =>
      _storage.write(key: 'history_$hostId', value: jsonEncode(history));
}
