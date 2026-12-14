import 'dart:convert';
import 'dart:isolate';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../vault/domain/vault_store.dart';
import '../domain/sync.dart';
import '../../../core/i18n.dart';

/// File layout: `SHLS` + format version byte + 16-byte salt + 12-byte nonce + AES-256-GCM ciphertext + 16-byte
/// MAC. Header and salt are authenticated as associated data. The key comes from the master password with
/// Argon2id (19 MiB, 2 passes, the OWASP minimum) so a stolen file cannot be brute-forced cheaply.
class Argon2SyncCrypto implements SyncCrypto {
  const Argon2SyncCrypto();

  static final _header = [...ascii.encode('SHLS'), 1];
  static const _saltLength = 16;
  static const _nonceLength = 12;
  static const _macLength = 16;

  @override
  Future<SyncKey> derive(String password, {List<int>? salt}) async {
    final nonce = salt ?? SecretKeyData.random(length: _saltLength).bytes;
    // Pure-Dart Argon2 takes seconds on a phone; keep it off the UI isolate.
    final key = await Isolate.run(() async {
      final kdf = Argon2id(parallelism: 1, memory: 19456, iterations: 2, hashLength: 32);
      final derived = await kdf.deriveKeyFromPassword(password: password, nonce: nonce);
      return derived.extractBytes();
    });
    return (salt: nonce, key: key);
  }

  @override
  List<int>? saltOf(Uint8List file) {
    final prefix = _header.length;
    if (file.length < prefix + _saltLength + _nonceLength + _macLength) return null;
    for (var i = 0; i < prefix; i++) {
      if (file[i] != _header[i]) return null;
    }
    return file.sublist(prefix, prefix + _saltLength);
  }

  @override
  Future<Uint8List> seal(VaultSnapshot snapshot, SyncKey key) async {
    final aad = [..._header, ...key.salt];
    final box = await AesGcm.with256bits().encrypt(
      utf8.encode(jsonEncode({'collections': snapshot})),
      secretKey: SecretKey(key.key),
      aad: aad,
    );
    return Uint8List.fromList([...aad, ...box.nonce, ...box.cipherText, ...box.mac.bytes]);
  }

  @override
  Future<VaultSnapshot?> open(Uint8List file, SyncKey key) async {
    final salt = saltOf(file);
    if (salt == null) return null;
    final start = _header.length + _saltLength;
    final box = SecretBox(
      file.sublist(start + _nonceLength, file.length - _macLength),
      nonce: file.sublist(start, start + _nonceLength),
      mac: Mac(file.sublist(file.length - _macLength)),
    );
    try {
      final clear = await AesGcm.with256bits().decrypt(box, secretKey: SecretKey(key.key), aad: file.sublist(0, start));
      final collections =
          (jsonDecode(utf8.decode(clear)) as Map<String, Object?>)['collections']! as Map<String, Object?>;
      return {
        for (final collection in collections.entries)
          collection.key: {
            for (final record in (collection.value! as Map<String, Object?>).entries)
              record.key: record.value! as VaultRecord,
          },
      };
    } on SecretBoxAuthenticationError {
      return null;
    }
  }
}

/// Folders come from Android's document picker (Storage Access Framework), so any app that syncs a folder,
/// such as Syncthing, works without storage permissions.
class SafFolderAccess implements SyncFolderAccess {
  const SafFolderAccess();

  static const _channel = MethodChannel('shelly/folder');

  @override
  Future<FolderTarget?> pick() async {
    final picked = await _channel.invokeMapMethod<String, String>('pick');
    if (picked == null) return null;
    return FolderTarget(uri: picked['uri']!, name: picked['name']!);
  }

  @override
  Future<Result<Uint8List?>> read(FolderTarget folder, String name) async {
    try {
      return Ok(await _channel.invokeMethod<Uint8List>('read', {'uri': folder.uri, 'name': name}));
    } on PlatformException catch (e) {
      return Err(StorageFailure(tr('No se pudo leer la carpeta: {0}', [e.message])));
    }
  }

  @override
  Future<Result<void>> write(FolderTarget folder, String name, Uint8List bytes) async {
    try {
      await _channel.invokeMethod<void>('write', {'uri': folder.uri, 'name': name, 'bytes': bytes});
      return const Ok(null);
    } on PlatformException catch (e) {
      return Err(StorageFailure(tr('No se pudo escribir en la carpeta: {0}', [e.message])));
    }
  }
}

class SecureStorageSyncState implements SyncStateStore {
  const SecureStorageSyncState([this._storage = const FlutterSecureStorage()]);

  static const _settingsKey = 'sync_settings';
  static const _keyKey = 'sync_key';

  final FlutterSecureStorage _storage;

  @override
  Future<SyncSettings?> loadSettings() async {
    final raw = await _storage.read(key: _settingsKey);
    if (raw == null) return null;
    final data = jsonDecode(raw) as Map<String, Object?>;
    final lastSync = data['lastSync'] as int?;
    final SyncTarget target = switch (data['kind']) {
      'git' => GitTarget(url: data['url']! as String, keyId: data['keyId']! as String),
      _ => FolderTarget(uri: data['uri']! as String, name: data['name']! as String),
    };
    return (target: target, lastSync: lastSync == null ? null : DateTime.fromMillisecondsSinceEpoch(lastSync));
  }

  @override
  Future<void> saveSettings(SyncSettings settings) => _storage.write(
    key: _settingsKey,
    value: jsonEncode({
      ...switch (settings.target) {
        FolderTarget(:final uri, :final name) => {'kind': 'folder', 'uri': uri, 'name': name},
        GitTarget(:final url, :final keyId) => {'kind': 'git', 'url': url, 'keyId': keyId},
      },
      'lastSync': settings.lastSync?.millisecondsSinceEpoch,
    }),
  );

  @override
  Future<SyncKey?> loadKey() async {
    final raw = await _storage.read(key: _keyKey);
    if (raw == null) return null;
    final data = jsonDecode(raw) as Map<String, Object?>;
    return (salt: base64Decode(data['salt']! as String), key: base64Decode(data['key']! as String));
  }

  @override
  Future<void> saveKey(SyncKey key) =>
      _storage.write(key: _keyKey, value: jsonEncode({'salt': base64Encode(key.salt), 'key': base64Encode(key.key)}));

  @override
  Future<void> clear() async {
    await _storage.delete(key: _settingsKey);
    await _storage.delete(key: _keyKey);
  }
}
