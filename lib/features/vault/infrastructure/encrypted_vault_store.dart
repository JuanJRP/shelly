import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../domain/merge.dart';
import '../domain/vault_store.dart';
import 'vault_key_source.dart';

typedef _Record = Map<String, Object?>;
typedef _Collections = Map<String, Map<String, _Record>>;

/// File layout: `SHLY` + format version byte + 12-byte nonce + AES-256-GCM ciphertext + 16-byte MAC.
/// Deleted records stay as tombstones so a later sync merge can tell a deletion from a record never seen.
class EncryptedVaultStore implements VaultStore {
  EncryptedVaultStore({required this._file, required this._keySource, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static final _header = Uint8List.fromList([...ascii.encode('SHLY'), 1]);
  static const _nonceLength = 12;
  static const _macLength = 16;

  final File _file;
  final VaultKeySource _keySource;
  final DateTime Function() _clock;
  final _cipher = AesGcm.with256bits();

  SecretKey? _key;
  _Collections? _collections;
  Future<void> _pending = Future.value();

  @override
  Future<Result<Map<String, VaultData>>> readCollection(String collection) => _serialized(() async {
    final records = (await _load())[collection] ?? const {};
    return Ok({
      for (final entry in records.entries)
        if (entry.value['deleted'] != true) entry.key: entry.value['data']! as VaultData,
    });
  });

  @override
  Future<Result<void>> put(String collection, String id, VaultData data) =>
      _serialized(() => _write(collection, id, {'updatedAt': _now(), 'deleted': false, 'data': data}));

  @override
  Future<Result<void>> remove(String collection, String id) =>
      _serialized(() => _write(collection, id, {'updatedAt': _now(), 'deleted': true}));

  @override
  Future<Result<VaultSnapshot>> mergeIn(VaultSnapshot incoming) => _serialized(() async {
    final merged = mergeSnapshots(await _load(), incoming);
    await _save(merged);
    _collections = merged;
    return Ok(merged);
  });

  int _now() => _clock().toUtc().millisecondsSinceEpoch;

  Future<Result<T>> _serialized<T>(Future<Result<T>> Function() action) {
    final result = _pending.then((_) async {
      try {
        return await action();
      } on _VaultError catch (e) {
        return Err<T>(StorageFailure(e.message));
      } on FileSystemException catch (e) {
        return Err<T>(StorageFailure('Vault file: ${e.message}'));
      } on SecretBoxAuthenticationError {
        return Err<T>(const StorageFailure('Vault cannot be decrypted with the stored key'));
      } on FormatException catch (e) {
        return Err<T>(StorageFailure('Vault is corrupt: ${e.message}'));
      }
    });
    _pending = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  Future<Result<void>> _write(String collection, String id, _Record record) async {
    final current = await _load();
    final updated = {
      ...current,
      collection: {...?current[collection], id: record},
    };
    await _save(updated);
    _collections = updated;
    return const Ok(null);
  }

  Future<_Collections> _load() async {
    final cached = _collections;
    if (cached != null) return cached;

    if (!await _file.exists()) {
      _key = await _readOrCreateKey();
      return _collections = {};
    }

    // Never generate a new key here: it would make the existing file unreadable for good.
    final keyBytes = await _keySource.read();
    if (keyBytes == null) {
      throw const _VaultError('Vault file exists but its key is missing');
    }
    final key = SecretKey(keyBytes);

    final bytes = await _file.readAsBytes();
    final minLength = _header.length + _nonceLength + _macLength;
    if (bytes.length < minLength || !_hasHeader(bytes)) {
      throw const FormatException('unknown header');
    }
    final body = bytes.sublist(_header.length);
    final box = SecretBox(
      body.sublist(_nonceLength, body.length - _macLength),
      nonce: body.sublist(0, _nonceLength),
      mac: Mac(body.sublist(body.length - _macLength)),
    );
    final clearText = await _cipher.decrypt(box, secretKey: key, aad: _header);
    final document = jsonDecode(utf8.decode(clearText)) as Map<String, Object?>;

    _key = key;
    return _collections = {
      for (final collection in (document['collections']! as Map<String, Object?>).entries)
        collection.key: {
          for (final record in (collection.value! as Map<String, Object?>).entries)
            record.key: record.value! as _Record,
        },
    };
  }

  Future<SecretKey> _readOrCreateKey() async {
    final existing = await _keySource.read();
    if (existing != null) return SecretKey(existing);
    final key = await _cipher.newSecretKey();
    await _keySource.write(await key.extractBytes());
    return key;
  }

  bool _hasHeader(Uint8List bytes) {
    for (var i = 0; i < _header.length; i++) {
      if (bytes[i] != _header[i]) return false;
    }
    return true;
  }

  Future<void> _save(_Collections collections) async {
    final clearText = utf8.encode(jsonEncode({'collections': collections}));
    final box = await _cipher.encrypt(clearText, secretKey: _key!, aad: _header);

    // Write-then-rename so a crash mid-write never leaves a truncated vault.
    final temp = File('${_file.path}.tmp');
    await temp.parent.create(recursive: true);
    await temp.writeAsBytes([..._header, ...box.nonce, ...box.cipherText, ...box.mac.bytes], flush: true);
    await temp.rename(_file.path);
  }
}

class _VaultError implements Exception {
  const _VaultError(this.message);

  final String message;
}
