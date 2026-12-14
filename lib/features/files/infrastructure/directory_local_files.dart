import 'dart:io';

import 'package:file_selector/file_selector.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../domain/local_files.dart';
import 'saf_local_files.dart';
import '../../../core/i18n.dart';

/// The desktop side of the file browser: a plain folder of the computer. Ids are absolute paths.
class DirectoryLocalFiles extends SafLocalFiles {
  const DirectoryLocalFiles();

  @override
  Future<LocalFolder?> pickFolder() async {
    final path = await getDirectoryPath();
    if (path == null) return null;
    return (uri: path, name: path.split(Platform.pathSeparator).where((p) => p.isNotEmpty).lastOrNull ?? path);
  }

  @override
  Future<List<PickedFile>> pickFiles() async => [
    for (final file in await openFiles()) (id: file.path, name: file.name, size: await file.length()),
  ];

  @override
  Future<Result<void>> copyPicked(String id, String path) => _guard(() => File(id).copy(path));

  @override
  Future<Result<List<LocalEntry>>> list(LocalFolder folder, String? directoryId) => _guard(() async {
    final entries = <LocalEntry>[];
    await for (final entity in Directory(directoryId ?? folder.uri).list(followLinks: false)) {
      final stat = await entity.stat();
      entries.add((
        id: entity.path,
        name: entity.uri.pathSegments.where((s) => s.isNotEmpty).last,
        isDirectory: stat.type == FileSystemEntityType.directory,
        size: stat.size,
        modified: stat.modified,
      ));
    }
    return entries;
  });

  @override
  Future<Result<void>> copyIn(LocalFolder folder, String id, String path) => _guard(() => File(id).copy(path));

  @override
  Future<Result<void>> copyOut(LocalFolder folder, String? directoryId, String name, String path) =>
      _guard(() => File(path).copy('${directoryId ?? folder.uri}${Platform.pathSeparator}$name'));

  @override
  Future<Result<void>> delete(LocalFolder folder, String id) => _guard(
    () => FileSystemEntity.isDirectory(id).then((dir) => (dir ? Directory(id) : File(id)).delete(recursive: dir)),
  );

  static Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on FileSystemException catch (e) {
      return Err(StorageFailure(tr('No se pudo usar la carpeta: {0}', [e.osError?.message ?? e.message])));
    }
  }
}
