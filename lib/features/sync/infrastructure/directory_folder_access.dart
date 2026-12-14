import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../domain/sync.dart';
import '../../../core/i18n.dart';

/// On desktop the sync folder is a plain directory, such as one Syncthing or Nextcloud keeps in step.
class DirectoryFolderAccess implements SyncFolderAccess {
  const DirectoryFolderAccess();

  @override
  Future<FolderTarget?> pick() async {
    final path = await getDirectoryPath();
    if (path == null) return null;
    return FolderTarget(
      uri: path,
      name: path.split(Platform.pathSeparator).where((p) => p.isNotEmpty).lastOrNull ?? path,
    );
  }

  @override
  Future<Result<Uint8List?>> read(FolderTarget folder, String name) async {
    final file = File('${folder.uri}${Platform.pathSeparator}$name');
    try {
      return Ok(await file.exists() ? await file.readAsBytes() : null);
    } on FileSystemException catch (e) {
      return Err(StorageFailure(tr('No se pudo leer la carpeta: {0}', [e.osError?.message ?? e.message])));
    }
  }

  @override
  Future<Result<void>> write(FolderTarget folder, String name, Uint8List bytes) async {
    final target = '${folder.uri}${Platform.pathSeparator}$name';
    try {
      // Written aside and renamed, so a sync tool never picks up half a file.
      final partial = File('$target.partial');
      await partial.writeAsBytes(bytes, flush: true);
      await partial.rename(target);
      return const Ok(null);
    } on FileSystemException catch (e) {
      return Err(StorageFailure(tr('No se pudo escribir en la carpeta: {0}', [e.osError?.message ?? e.message])));
    }
  }
}
