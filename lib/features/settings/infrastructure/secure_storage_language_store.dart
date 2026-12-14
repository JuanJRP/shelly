import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/app_language.dart';

class SecureStorageLanguageStore implements LanguageStore {
  const SecureStorageLanguageStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'app_language';

  final FlutterSecureStorage _storage;

  @override
  Future<AppLanguage?> load() async => AppLanguage.values.asNameMap()[await _storage.read(key: _key)];

  @override
  Future<void> save(AppLanguage language) => _storage.write(key: _key, value: language.name);
}
