import 'dart:typed_data';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../vault/domain/vault_store.dart';
import '../domain/sync.dart';

const minPasswordLength = 8;

class SyncService {
  SyncService({
    required this._vault,
    required this._folders,
    required this._crypto,
    required this._state,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final VaultStore _vault;
  final SyncFolderAccess _folders;
  final SyncCrypto _crypto;
  final SyncStateStore _state;
  final DateTime Function() _clock;

  Future<Result<bool>> folderHasVault(SyncFolder folder) async => switch (await _folders.read(folder, syncFileName)) {
    Ok(:final value) => Ok(value != null),
    Err(:final failure) => Err(failure),
  };

  /// Joins the vault already in [folder] with [password], or starts one there when the folder has none.
  Future<Result<SyncSettings>> enable(SyncFolder folder, String password) async {
    final Uint8List? existing;
    switch (await _folders.read(folder, syncFileName)) {
      case Ok(:final value):
        existing = value;
      case Err(:final failure):
        return Err(failure);
    }

    final SyncKey key;
    if (existing == null) {
      if (password.length < minPasswordLength) {
        return const Err(ValidationFailure('Usa al menos $minPasswordLength caracteres'));
      }
      key = await _crypto.derive(password);
    } else {
      final salt = _crypto.saltOf(existing);
      if (salt == null) return const Err(StorageFailure('$syncFileName no es un archivo de Shelly'));
      key = await _crypto.derive(password, salt: salt);
      if (await _crypto.open(existing, key) == null) {
        return const Err(ValidationFailure('Contraseña incorrecta'));
      }
    }

    await _state.saveKey(key);
    await _state.saveSettings((folder: folder, lastSync: null));
    return syncNow();
  }

  Future<Result<SyncSettings>> syncNow() async {
    final settings = await _state.loadSettings();
    final key = await _state.loadKey();
    if (settings == null || key == null) return const Err(StorageFailure('La sincronización no está activada'));

    final VaultSnapshot remote;
    switch (await _folders.read(settings.folder, syncFileName)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: null):
        remote = {};
      case Ok(value: final bytes?):
        final salt = _crypto.saltOf(bytes);
        if (salt == null) return const Err(StorageFailure('$syncFileName no es un archivo de Shelly'));
        if (!_sameBytes(salt, key.salt)) return const Err(PasswordChangedFailure());
        final opened = await _crypto.open(bytes, key);
        if (opened == null) return const Err(PasswordChangedFailure());
        remote = opened;
    }

    switch (await _vault.mergeIn(remote)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final merged):
        if (await _folders.write(settings.folder, syncFileName, await _crypto.seal(merged, key)) case Err(
          :final failure,
        )) {
          return Err(failure);
        }
    }
    final synced = (folder: settings.folder, lastSync: _clock());
    await _state.saveSettings(synced);
    return Ok(synced);
  }

  /// Re-encrypts the synced file with a new password; other devices are asked for it on their next sync.
  Future<Result<void>> changePassword(String password, String confirmation) async {
    if (password.length < minPasswordLength) {
      return const Err(ValidationFailure('Usa al menos $minPasswordLength caracteres'));
    }
    if (password != confirmation) return const Err(ValidationFailure('Las contraseñas no coinciden'));
    final settings = await _state.loadSettings();
    if (settings == null) return const Err(StorageFailure('La sincronización no está activada'));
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
    final sealed = await _crypto.seal(current, key);
    if (await _folders.write(settings.folder, syncFileName, sealed) case Err(:final failure)) return Err(failure);
    await _state.saveKey(key);
    return const Ok(null);
  }

  /// After the password was changed elsewhere: checks [password] against the file and keeps the new key.
  Future<Result<SyncSettings>> unlockWithNewPassword(String password) async {
    final settings = await _state.loadSettings();
    if (settings == null) return const Err(StorageFailure('La sincronización no está activada'));
    return enable(settings.folder, password);
  }

  Future<void> disable() => _state.clear();
}

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
