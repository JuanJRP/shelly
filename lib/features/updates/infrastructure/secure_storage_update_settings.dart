import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/updates.dart';

class SecureStorageUpdateSettings implements UpdateSettingsStore {
  const SecureStorageUpdateSettings([this._storage = const FlutterSecureStorage()]);

  static const _key = 'update_settings';

  final FlutterSecureStorage _storage;

  @override
  Future<UpdateSettings> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return (checkOnStart: true, lastCheck: null);
    final data = jsonDecode(raw) as Map<String, Object?>;
    return (
      checkOnStart: data['checkOnStart'] as bool? ?? true,
      lastCheck: DateTime.tryParse(data['lastCheck'] as String? ?? ''),
    );
  }

  @override
  Future<void> save(UpdateSettings settings) => _storage.write(
    key: _key,
    value: jsonEncode({'checkOnStart': settings.checkOnStart, 'lastCheck': settings.lastCheck?.toIso8601String()}),
  );
}
