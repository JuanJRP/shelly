import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/failure.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/connection/domain/services/ssh_connector.dart';
import 'package:shelly/features/files/application/files_providers.dart';
import 'package:shelly/features/files/domain/local_files.dart';
import 'package:shelly/features/files/presentation/view_models/file_browser_view_model.dart';

class FakeLocalFiles implements LocalFiles {
  final calls = <String>[];
  Result<void> copyOutResult = const Ok(null);

  @override
  Future<String> scratchPath(String name) async => '/tmp/scratch-$name';

  @override
  Future<void> discardScratch(String path) async => calls.add('discard $path');

  @override
  Future<Result<void>> copyIn(LocalFolder folder, String id, String path) async {
    calls.add('copyIn $id $path');
    return const Ok(null);
  }

  @override
  Future<Result<void>> copyOut(LocalFolder folder, String? directoryId, String name, String path) async {
    calls.add('copyOut $directoryId $name $path');
    return copyOutResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeRemoteFiles implements RemoteFiles {
  FakeRemoteFiles(this.calls);

  final List<String> calls;
  Result<void> downloadResult = const Ok(null);

  @override
  Future<Result<void>> download(String remotePath, String localPath, {void Function(int bytes)? onProgress}) async {
    calls.add('download $remotePath $localPath');
    return downloadResult;
  }

  @override
  Future<Result<void>> upload(String localPath, String remotePath, {void Function(int bytes)? onProgress}) async {
    calls.add('upload $localPath $remotePath');
    return const Ok(null);
  }

  @override
  Future<Result<Uint8List>> read(String path) => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const folder = (uri: 'content://tree', name: 'Descargas');
  late FakeLocalFiles local;
  late FakeRemoteFiles remote;

  setUp(() {
    local = FakeLocalFiles();
    remote = FakeRemoteFiles(local.calls);
  });

  test('goes through a scratch file both ways and always discards it', () async {
    final copy = CopyFiles(local);
    await copy.toPhone(remote, '/srv/app.log', folder, 'dir', 'app.log');
    await copy.toServer(
      folder,
      (id: 'doc', name: 'notes.txt', isDirectory: false, size: 3, modified: null),
      remote,
      '/home/u/notes.txt',
    );

    expect(local.calls, [
      'download /srv/app.log /tmp/scratch-app.log',
      'copyOut dir app.log /tmp/scratch-app.log',
      'discard /tmp/scratch-app.log',
      'copyIn doc /tmp/scratch-notes.txt',
      'upload /tmp/scratch-notes.txt /home/u/notes.txt',
      'discard /tmp/scratch-notes.txt',
    ]);
  });

  test('a failed download is not copied to the phone', () async {
    remote.downloadResult = const Err(ConnectionFailure('Permission denied'));

    final result = await CopyFiles(local).toPhone(remote, '/root/x', folder, null, 'x');

    expect((result as Err).failure.message, 'Permission denied');
    expect(local.calls.where((c) => c.startsWith('copyOut')), isEmpty);
    expect(local.calls.last, 'discard /tmp/scratch-x');
  });

  test('formats sizes and permissions like ls', () {
    expect(formatSize(512), '512 B');
    expect(formatSize(1536), '1.5 KB');
    expect(formatSize(5 * 1024 * 1024), '5.0 MB');
    expect(permissionString(493), 'rwxr-xr-x');
    expect(permissionString(416), 'rw-r-----');
  });
}
