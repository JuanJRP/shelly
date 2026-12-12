import 'dart:typed_data';

import '../../../core/result.dart';
import '../../vault/domain/vault_store.dart';

const syncFileName = 'shelly.vault';

sealed class SyncTarget {
  const SyncTarget();

  String get label;
}

/// A folder picked with the system document picker; [uri] only means something to [SyncFolderAccess].
final class FolderTarget extends SyncTarget {
  const FolderTarget({required this.uri, required this.name});

  final String uri;
  final String name;

  @override
  String get label => name;
}

/// A repository reached over SSH with one of the user's keys, e.g. `git@github.com:user/vault.git`.
final class GitTarget extends SyncTarget {
  const GitTarget({required this.url, required this.keyId});

  final String url;
  final String keyId;

  @override
  String get label => parseGitUrl(url)?.path ?? url;
}

typedef GitUrl = ({String user, String host, int port, String path});

/// Accepts `user@host:path` and `ssh://user@host[:port]/path`; null for anything else.
GitUrl? parseGitUrl(String url) {
  final trimmed = url.trim();
  final ssh = RegExp(r'^ssh://(?:([^@/]+)@)?([^:/]+)(?::(\d+))?/(.+)$').firstMatch(trimmed);
  if (ssh != null) {
    return (user: ssh[1] ?? 'git', host: ssh[2]!, port: int.parse(ssh[3] ?? '22'), path: '/${ssh[4]}');
  }
  final scp = RegExp(r'^(?:([^@/]+)@)?([^:/]+):([^/].*)$').firstMatch(trimmed);
  if (scp != null) return (user: scp[1] ?? 'git', host: scp[2]!, port: 22, path: scp[3]!);
  return null;
}

/// Device-local; [lastSync] is null until the first sync succeeds.
typedef SyncSettings = ({SyncTarget target, DateTime? lastSync});

/// Derived from the master password; the password itself is never stored.
typedef SyncKey = ({List<int> salt, List<int> key});

/// Where the synced file lives. One instance serves one sync: Git remembers what it read so the write builds
/// on it.
abstract interface class SyncBackend {
  Future<Result<Uint8List?>> read();

  Future<Result<void>> write(Uint8List bytes);
}

typedef SyncVersion = ({DateTime time, Uint8List file});

/// A backend that keeps earlier versions of the file, newest first.
abstract interface class VersionedBackend implements SyncBackend {
  Future<Result<List<SyncVersion>>> history(int count);
}

abstract interface class SyncFolderAccess {
  Future<FolderTarget?> pick();

  Future<Result<Uint8List?>> read(FolderTarget folder, String name);

  Future<Result<void>> write(FolderTarget folder, String name, Uint8List bytes);
}

typedef HostKeyCheck = Future<bool> Function(String host, int port, String keyType, String fingerprint);

abstract interface class GitTransport {
  SyncBackend open(GitTarget target, {required String privateKey, required HostKeyCheck verifyHostKey});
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
