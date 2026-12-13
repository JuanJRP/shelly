import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class VaultKeySource {
  Future<List<int>?> read();

  Future<void> write(List<int> key);
}

class SecureStorageVaultKeySource implements VaultKeySource {
  const SecureStorageVaultKeySource([this._storage = const FlutterSecureStorage()]);

  static const _entryName = 'vault_key';

  final FlutterSecureStorage _storage;

  @override
  Future<List<int>?> read() async {
    final encoded = await _storage.read(key: _entryName);
    return encoded == null ? null : base64Decode(encoded);
  }

  @override
  Future<void> write(List<int> key) => _storage.write(key: _entryName, value: base64Encode(key));
}
