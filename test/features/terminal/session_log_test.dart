import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/terminal/domain/session_log.dart';
import 'package:shelly/features/terminal/infrastructure/encrypted_session_logs.dart';

void main() {
  test('plain text drops colors, titles and cursor moves and applies backspaces', () {
    expect(
      plainText('\x1b]0;user@nas: ~\x07\x1b[01;32muser@nas\x1b[00m:~\$ lsx\x08 -l\r\ntotal 0\r\n\x1b[?2004h'),
      'user@nas:~\$ ls -l\ntotal 0\n',
    );
  });

  test('logs are encrypted on disk, listed newest first and read back', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final root = await Directory.systemTemp.createTemp('shelly_logs');
    addTearDown(() => root.delete(recursive: true));
    final logs = EncryptedSessionLogs(root: () async => root);

    final first = await logs.start('nas');
    first.add(utf8.encode('secret-output '));
    first.add(utf8.encode('more'));
    await first.close();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await (await logs.start('web')).close();

    final listed = (await logs.list() as Ok<List<SessionLogInfo>>).value;
    expect(listed.map((l) => l.title), ['web', 'nas']);
    expect((await logs.read(listed.last.id) as Ok<String>).value, 'secret-output more');

    final file = File('${root.path}/session_logs/${listed.last.id}.log');
    expect(utf8.decode(await file.readAsBytes(), allowMalformed: true), isNot(contains('secret-output')));

    await file.writeAsBytes([0, 0, 1, 0, 42], mode: FileMode.append);
    expect((await logs.read(listed.last.id) as Ok<String>).value, 'secret-output more');

    await logs.delete(listed.last.id);
    expect((await logs.list() as Ok<List<SessionLogInfo>>).value, hasLength(1));
  });
}
