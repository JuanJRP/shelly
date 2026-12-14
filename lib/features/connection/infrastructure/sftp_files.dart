import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../domain/services/ssh_connector.dart';
import '../../../core/i18n.dart';

class SftpFiles implements RemoteFiles {
  SftpFiles(this._clients, this._sftp);

  final List<SSHClient> _clients;
  final SftpClient _sftp;

  static final _writeMode = SftpFileOpenMode.create | SftpFileOpenMode.truncate | SftpFileOpenMode.write;

  @override
  Future<Result<String>> home() => _guard(() => _sftp.absolute('.'));

  @override
  Future<Result<List<RemoteEntry>>> list(String directory) => _guard(() async {
    final names = await _sftp.listdir(directory);
    return [
      for (final name in names)
        if (name.filename != '.' && name.filename != '..')
          (
            name: name.filename,
            isDirectory: name.attr.isDirectory,
            size: name.attr.size ?? 0,
            permissions: (name.attr.mode?.value ?? 0) & 0x1ff,
            modified: name.attr.modifyTime == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(name.attr.modifyTime! * 1000),
          ),
    ];
  });

  @override
  Future<Result<void>> download(String remotePath, String localPath, {void Function(int bytes)? onProgress}) =>
      _guard(() async {
        final file = await _sftp.open(remotePath);
        final sink = File(localPath).openWrite();
        try {
          await sink.addStream(file.read(onProgress: onProgress));
        } finally {
          await sink.close();
          await file.close();
        }
      });

  @override
  Future<Result<void>> upload(String localPath, String remotePath, {void Function(int bytes)? onProgress}) =>
      _guard(() async {
        final file = await _sftp.open(remotePath, mode: _writeMode);
        try {
          await file.write(File(localPath).openRead().map(Uint8List.fromList), onProgress: onProgress).done;
        } finally {
          await file.close();
        }
      });

  @override
  Future<Result<Uint8List>> read(String path) => _guard(() async {
    final file = await _sftp.open(path);
    try {
      return await file.readBytes();
    } finally {
      await file.close();
    }
  });

  @override
  Future<Result<void>> write(String path, List<int> bytes) => _guard(() async {
    final file = await _sftp.open(path, mode: _writeMode);
    try {
      await file.writeBytes(Uint8List.fromList(bytes));
    } finally {
      await file.close();
    }
  });

  @override
  Future<Result<void>> rename(String from, String to) => _guard(() => _sftp.rename(from, to));

  @override
  Future<Result<void>> delete(String path, {required bool isDirectory}) => _guard(() => _delete(path, isDirectory));

  Future<void> _delete(String path, bool isDirectory) async {
    if (!isDirectory) return _sftp.remove(path);
    for (final child in await _sftp.listdir(path)) {
      if (child.filename == '.' || child.filename == '..') continue;
      // Directory listings report links as links, so a link to a directory is removed, never followed.
      await _delete('$path/${child.filename}', child.attr.isDirectory);
    }
    await _sftp.rmdir(path);
  }

  @override
  Future<Result<void>> makeDirectory(String path) => _guard(() => _sftp.mkdir(path));

  @override
  Future<Result<void>> setPermissions(String path, int permissions) =>
      _guard(() => _sftp.setStat(path, SftpFileAttrs(mode: SftpFileMode.value(permissions & 0xfff))));

  @override
  void close() {
    _sftp.close();
    for (final client in _clients.reversed) {
      client.close();
    }
  }

  static Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on SftpStatusError catch (e) {
      return Err(ConnectionFailure(e.message));
    } on SftpError catch (e) {
      return Err(ConnectionFailure('$e'));
    } on SSHError catch (e) {
      return Err(ConnectionFailure(tr('Se perdió la conexión ({0})', [e])));
    } on FileSystemException catch (e) {
      return Err(StorageFailure(tr('No se pudo usar el archivo local ({0})', [e.osError?.message ?? e.message])));
    }
  }
}
