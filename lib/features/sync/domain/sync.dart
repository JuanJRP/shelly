import 'dart:typed_data';

import '../../../core/result.dart';
import '../../vault/domain/vault_store.dart';

const syncFileName = 'shelly.vault';

/// A folder the user picked; [uri] is opaque and only means something to [SyncFolderAccess].
typedef SyncFolder = ({String uri, String name});

/// Device-local; [lastSync] is null until the first sync succeeds.
typedef SyncSettings = ({SyncFolder folder, DateTime? lastSync});

/// Derived from the master password; the password itself is never stored.
typedef SyncKey = ({List<int> salt, List<int> key});

abstract interface class SyncFolderAccess {
  Future<SyncFolder?> pick();

  Future<Result<Uint8List?>> read(SyncFolder folder, String name);

  Future<Result<void>> write(SyncFolder folder, String name, Uint8List bytes);
}

abstract interface class SyncCrypto {
  /// A fresh salt when [salt] is null.
  Future<SyncKey> derive(String password, {List<int>? salt});

  /// Null when [file] is not a Shelly sync file.
  List<int>? saltOf(Uint8List file);

  Future<Uint8List> seal(VaultSnapshot snapshot, SyncKey key);

  /// Null when [key] cannot decrypt [file].
  Future<VaultSnapshot?> open(Uint8List file, SyncKey key);
}

abstract interface class SyncStateStore {
  Future<SyncSettings?> loadSettings();

  Future<void> saveSettings(SyncSettings settings);

  Future<SyncKey?> loadKey();

  Future<void> saveKey(SyncKey key);

  Future<void> clear();
}
