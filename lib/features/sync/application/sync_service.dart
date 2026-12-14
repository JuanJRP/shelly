import 'dart:typed_data';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../vault/domain/vault_store.dart';
import '../domain/sync.dart';
import '../../../core/i18n.dart';

const minPasswordLength = 8;

typedef OpenBackend = Future<Result<SyncBackend>> Function(SyncTarget target);

class SyncService {
  SyncService({
    required this._vault,
    required this._openBackend,
    required this._crypto,
    required this._state,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final VaultStore _vault;
  final OpenBackend _openBackend;
  final SyncCrypto _crypto;
  final SyncStateStore _state;
  final DateTime Function() _clock;

  Future<Result<Uint8List?>> _readFrom(SyncTarget target) async => switch (await _openBackend(target)) {
    Ok(:final value) => value.read(),
    Err(:final failure) => Err(failure),
  };

  Future<Result<bool>> targetHasVault(SyncTarget target) async => switch (await _readFrom(target)) {
    Ok(:final value) => Ok(value != null),
    Err(:final failure) => Err(failure),
  };

  /// Joins the vault already at [target] with [password], or starts one there when it has none.
  Future<Result<SyncSettings>> enable(SyncTarget target, String password) async {
    final Uint8List? existing;
    switch (await _readFrom(target)) {
      case Ok(:final value):
        existing = value;
      case Err(:final failure):
        return Err(failure);
    }

    final SyncKey key;
    if (existing == null) {
      if (password.length < minPasswordLength) {
        return Err(ValidationFailure(tr('Usa al menos {0} caracteres', [minPasswordLength])));
      }
      key = await _crypto.derive(password);
    } else {
      final salt = _crypto.saltOf(existing);
      if (salt == null) return Err(StorageFailure(tr('{0} no es un archivo de Shelly', [syncFileName])));
      key = await _crypto.derive(password, salt: salt);
      if (await _crypto.open(existing, key) == null) {
        return Err(ValidationFailure(tr('Contraseña incorrecta')));
      }
    }

    await _state.saveKey(key);
    await _state.saveSettings((target: target, lastSync: null));
    return syncNow();
  }

  Future<Result<SyncSettings>> syncNow() async {
    final settings = await _state.loadSettings();
    final key = await _state.loadKey();
    if (settings == null || key == null) return Err(StorageFailure(tr('La sincronización no está activada')));

    var result = await _syncOnce(settings.target, key);
    // Another device pushed between this read and write; a second pass merges its changes too.
    if (result case Err(failure: RemoteChangedFailure())) result = await _syncOnce(settings.target, key);
    if (result case Err(:final failure)) return Err(failure);

    final synced = (target: settings.target, lastSync: _clock());
    await _state.saveSettings(synced);
    return Ok(synced);
  }

  Future<Result<void>> _syncOnce(SyncTarget target, SyncKey key) async {
    final SyncBackend backend;
    switch (await _openBackend(target)) {
      case Ok(:final value):
        backend = value;
      case Err(:final failure):
        return Err(failure);
    }

    final VaultSnapshot remote;
    switch (await backend.read()) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: null):
        remote = {};
      case Ok(value: final bytes?):
        final salt = _crypto.saltOf(bytes);
        if (salt == null) return Err(StorageFailure(tr('{0} no es un archivo de Shelly', [syncFileName])));
        if (!_sameBytes(salt, key.salt)) return Err(PasswordChangedFailure());
        final opened = await _crypto.open(bytes, key);
        if (opened == null) return Err(PasswordChangedFailure());
        remote = opened;
    }

    switch (await _vault.mergeIn(remote)) {
      case Err(:final failure):
        return Err(failure);
      // Skipping identical writes keeps Git history to real changes.
      case Ok(value: final merged) when _sameSnapshot(merged, remote):
        return const Ok(null);
      case Ok(value: final merged):
        return backend.write(await _crypto.seal(merged, key));
    }
  }

  /// Re-encrypts the synced file with a new password; other devices are asked for it on their next sync.
  Future<Result<void>> changePassword(String password, String confirmation) async {
    if (password.length < minPasswordLength) {
      return Err(ValidationFailure(tr('Usa al menos {0} caracteres', [minPasswordLength])));
    }
    if (password != confirmation) return Err(ValidationFailure(tr('Las contraseñas no coinciden')));
    final settings = await _state.loadSettings();
    if (settings == null) return Err(StorageFailure(tr('La sincronización no está activada')));
    final synced = await syncNow();
    if (synced case Err(:final failure)) return Err(failure);

    final VaultSnapshot current;
    switch (await _vault.mergeIn({})) {
      case Ok(:final value):
        current = value;
      case Err(:final failure):
        return Err(failure);
    }
    final key = await _crypto.derive(password);
    final SyncBackend backend;
    switch (await _openBackend(settings.target)) {
      case Ok(:final value):
        backend = value;
      case Err(:final failure):
        return Err(failure);
    }
    if (await backend.read() case Err(:final failure)) return Err(failure);
    if (await backend.write(await _crypto.seal(current, key)) case Err(:final failure)) return Err(failure);
    await _state.saveKey(key);
    return const Ok(null);
  }

  /// After the password was changed elsewhere: checks [password] against the file and keeps the new key.
  Future<Result<SyncSettings>> unlockWithNewPassword(String password) async {
    final settings = await _state.loadSettings();
    if (settings == null) return Err(StorageFailure(tr('La sincronización no está activada')));
    return enable(settings.target, password);
  }

  Future<void> disable() => _state.clear();

  /// Empty when the backend keeps no versions (a plain folder).
  Future<Result<List<SyncVersion>>> history({int count = 10}) async {
    final settings = await _state.loadSettings();
    if (settings == null) return Err(StorageFailure(tr('La sincronización no está activada')));
    return switch (await _openBackend(settings.target)) {
      Ok(value: final VersionedBackend backend) => backend.history(count),
      Ok() => const Ok([]),
      Err(:final failure) => Err(failure),
    };
  }

  /// Makes [version] the current state everywhere: its records are saved again with today's date, and records
  /// created after it are deleted, so the next merge on every device lands on that version.
  Future<Result<SyncSettings>> restore(SyncVersion version) async {
    final key = await _state.loadKey();
    if (key == null) return Err(StorageFailure(tr('La sincronización no está activada')));
    final old = await _crypto.open(version.file, key);
    if (old == null) return Err(ValidationFailure(tr('Esa versión se cifró con otra contraseña maestra')));

    final VaultSnapshot current;
    switch (await _vault.mergeIn({})) {
      case Ok(:final value):
        current = value;
      case Err(:final failure):
        return Err(failure);
    }
    final now = _clock().toUtc().millisecondsSinceEpoch;
    final restored = <String, Map<String, VaultRecord>>{
      for (final collection in {...current.keys, ...old.keys})
        collection: {
          for (final id in {...?current[collection]?.keys, ...?old[collection]?.keys})
            id: {...?old[collection]?[id], 'deleted': old[collection]?[id]?['deleted'] ?? true, 'updatedAt': now},
        },
    };
    if (await _vault.mergeIn(restored) case Err(:final failure)) return Err(failure);
    return syncNow();
  }
}

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Records carry their change time, so equal times and deletion flags mean equal records.
bool _sameSnapshot(VaultSnapshot a, VaultSnapshot b) {
  int count(VaultSnapshot s) => s.values.fold(0, (sum, records) => sum + records.length);
  if (count(a) != count(b)) return false;
  for (final MapEntry(key: collection, value: records) in a.entries) {
    for (final MapEntry(key: id, value: record) in records.entries) {
      final other = b[collection]?[id];
      if (other == null || other['updatedAt'] != record['updatedAt'] || other['deleted'] != record['deleted']) {
        return false;
      }
    }
  }
  return true;
}
