import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/failure.dart';
import '../../../core/id.dart';
import '../../../core/result.dart';
import '../domain/local_files.dart';
import '../../../core/i18n.dart';

class SafLocalFiles implements LocalFiles {
  const SafLocalFiles([this._storage = const FlutterSecureStorage()]);

  static const _channel = MethodChannel('shelly/folder');
  static const _folderKey = 'files_folder';

  final FlutterSecureStorage _storage;

  @override
  Future<LocalFolder?> pickFolder() async {
    final picked = await _channel.invokeMapMethod<String, String>('pick');
    if (picked == null) return null;
    return (uri: picked['uri']!, name: picked['name']!);
  }

  @override
  Future<List<PickedFile>> pickFiles() async {
    final picked = await _channel.invokeListMethod<Map<Object?, Object?>>('pickFiles');
    return [
      for (final file in picked ?? const <Map<Object?, Object?>>[])
        (id: file['uri']! as String, name: file['name']! as String, size: file['size']! as int),
    ];
  }

  @override
  Future<Result<void>> copyPicked(String id, String path) =>
      _guard(() => _channel.invokeMethod<void>('copyUri', {'uri': id, 'path': path}));

  @override
  Future<LocalFolder?> savedFolder() async {
    final saved = await _storage.read(key: _folderKey);
    if (saved == null) return null;
    final data = jsonDecode(saved) as Map<String, Object?>;
    return (uri: data['uri']! as String, name: data['name']! as String);
  }

  @override
  Future<void> saveFolder(LocalFolder folder) =>
      _storage.write(key: _folderKey, value: jsonEncode({'uri': folder.uri, 'name': folder.name}));

  @override
  Future<Result<List<LocalEntry>>> list(LocalFolder folder, String? directoryId) => _guard(() async {
    final entries = await _channel.invokeListMethod<Map<Object?, Object?>>('list', {
      'uri': folder.uri,
      'dir': directoryId,
    });
    return [
      for (final entry in entries ?? const <Map<Object?, Object?>>[])
        (
          id: entry['id']! as String,
          name: entry['name']! as String,
          isDirectory: entry['dir']! as bool,
          size: entry['size']! as int,
          modified: entry['modified'] == null ? null : DateTime.fromMillisecondsSinceEpoch(entry['modified']! as int),
        ),
    ];
  });

  @override
  Future<Result<void>> copyIn(LocalFolder folder, String id, String path) =>
      _guard(() => _channel.invokeMethod<void>('copyIn', {'uri': folder.uri, 'doc': id, 'path': path}));

  @override
  Future<Result<void>> copyOut(LocalFolder folder, String? directoryId, String name, String path) => _guard(
    () => _channel.invokeMethod<void>('copyOut', {'uri': folder.uri, 'dir': directoryId, 'name': name, 'path': path}),
  );

  @override
  Future<Result<void>> delete(LocalFolder folder, String id) =>
      _guard(() => _channel.invokeMethod<void>('delete', {'uri': folder.uri, 'doc': id}));

  @override
  Future<String> scratchPath(String name) async {
    final directory = Directory('${(await getTemporaryDirectory()).path}/transfers');
    await directory.create(recursive: true);
    return '${directory.path}/${newId()}-$name';
  }

  @override
  Future<void> discardScratch(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  static Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on PlatformException catch (e) {
      return Err(StorageFailure(tr('No se pudo usar la carpeta: {0}', [e.message])));
    }
  }
}
