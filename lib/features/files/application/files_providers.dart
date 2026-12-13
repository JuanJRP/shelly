import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../../connection/domain/services/ssh_connector.dart';
import '../domain/local_files.dart';

// Bound in app/dependencies.dart.
final localFilesProvider = Provider<LocalFiles>(
  (_) => throw UnimplementedError('localFilesProvider must be overridden'),
);

/// Server to phone and back, through a scratch file so that big files never sit in memory.
class CopyFiles {
  const CopyFiles(this._local);

  final LocalFiles _local;

  Future<Result<void>> toPhone(
    RemoteFiles remote,
    String remotePath,
    LocalFolder folder,
    String? directoryId,
    String name, {
    void Function(int bytes)? onProgress,
  }) => _throughScratch(name, (scratch) async {
    final downloaded = await remote.download(remotePath, scratch, onProgress: onProgress);
    if (downloaded is Err) return downloaded;
    return _local.copyOut(folder, directoryId, name, scratch);
  });

  Future<Result<void>> toServer(
    LocalFolder folder,
    LocalEntry entry,
    RemoteFiles remote,
    String remotePath, {
    void Function(int bytes)? onProgress,
  }) => _throughScratch(entry.name, (scratch) async {
    final copied = await _local.copyIn(folder, entry.id, scratch);
    if (copied is Err) return copied;
    return remote.upload(scratch, remotePath, onProgress: onProgress);
  });

  Future<Result<void>> pickedToServer(
    PickedFile file,
    RemoteFiles remote,
    String remotePath, {
    void Function(int bytes)? onProgress,
  }) => _throughScratch(file.name, (scratch) async {
    final copied = await _local.copyPicked(file.id, scratch);
    if (copied is Err) return copied;
    return remote.upload(scratch, remotePath, onProgress: onProgress);
  });

  /// Copies [directoryId] of [folder] (the folder itself when null) into [remoteDirectory], which may exist already.
  /// Returns how many files went up.
  Future<Result<int>> folderToServer(
    LocalFolder folder,
    RemoteFiles remote,
    String remoteDirectory, {
    String? directoryId,
    void Function(String name)? onFile,
  }) async {
    if (await remote.makeDirectory(remoteDirectory) case Err(:final failure)) {
      if (await remote.list(remoteDirectory) is Err) return Err(failure);
    }
    final List<LocalEntry> entries;
    switch (await _local.list(folder, directoryId)) {
      case Ok(:final value):
        entries = value;
      case Err(:final failure):
        return Err(failure);
    }
    var files = 0;
    for (final entry in entries) {
      final target = '$remoteDirectory/${entry.name}';
      if (entry.isDirectory) {
        switch (await folderToServer(folder, remote, target, directoryId: entry.id, onFile: onFile)) {
          case Ok(:final value):
            files += value;
          case Err(:final failure):
            return Err(failure);
        }
      } else {
        onFile?.call(entry.name);
        if (await toServer(folder, entry, remote, target) case Err(:final failure)) return Err(failure);
        files++;
      }
    }
    return Ok(files);
  }

  Future<Result<void>> _throughScratch(String name, Future<Result<void>> Function(String scratch) copy) async {
    final scratch = await _local.scratchPath(name);
    try {
      return await copy(scratch);
    } finally {
      await _local.discardScratch(scratch);
    }
  }
}

final copyFilesProvider = Provider((ref) => CopyFiles(ref.watch(localFilesProvider)));
