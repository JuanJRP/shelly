import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/files/domain/local_files.dart';
import 'package:shelly/features/files/infrastructure/directory_local_files.dart';
import 'package:shelly/features/sync/domain/sync.dart';
import 'package:shelly/features/sync/infrastructure/directory_folder_access.dart';

void main() {
  late Directory root;

  setUp(() async => root = await Directory.systemTemp.createTemp('shelly-desktop'));
  tearDown(() => root.delete(recursive: true));

  test('desktop file browser lists, copies in and out, and deletes', () async {
    const files = DirectoryLocalFiles();
    final LocalFolder folder = (uri: root.path, name: 'root');
    await Directory('${root.path}/sub').create();
    await File('${root.path}/a.txt').writeAsString('hola');

    final entries = (await files.list(folder, null) as Ok<List<LocalEntry>>).value;
    expect({for (final e in entries) e.name: e.isDirectory}, {'a.txt': false, 'sub': true});

    final scratch = '${root.path}/scratch';
    expect(await files.copyIn(folder, '${root.path}/a.txt', scratch), isA<Ok<void>>());
    expect(await files.copyOut(folder, '${root.path}/sub', 'b.txt', scratch), isA<Ok<void>>());
    expect(await File('${root.path}/sub/b.txt').readAsString(), 'hola');

    expect(await files.delete(folder, '${root.path}/sub'), isA<Ok<void>>());
    expect(await Directory('${root.path}/sub').exists(), isFalse);
    expect(await files.list(folder, '${root.path}/missing'), isA<Err<List<LocalEntry>>>());
  });

  test('desktop sync folder reads nothing until written, then the bytes', () async {
    const access = DirectoryFolderAccess();
    final folder = FolderTarget(uri: root.path, name: 'root');
    expect((await access.read(folder, 'shelly.sync') as Ok<Uint8List?>).value, isNull);
    await access.write(folder, 'shelly.sync', Uint8List.fromList([1, 2, 3]));
    expect((await access.read(folder, 'shelly.sync') as Ok<Uint8List?>).value, [1, 2, 3]);
    expect(File('${root.path}/shelly.sync.partial').existsSync(), isFalse);
  });
}
