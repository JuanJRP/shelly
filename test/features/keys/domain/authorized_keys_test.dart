import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/keys/domain/services/authorized_keys.dart';

void main() {
  test('adds the key once, with the permissions sshd wants', () async {
    final home = await Directory.systemTemp.createTemp('shelly-home');
    addTearDown(() => home.delete(recursive: true));
    final command = authorizedKeysCommand('ssh-ed25519 AAAAC3Nza key', "it's mine");

    for (var i = 0; i < 2; i++) {
      final run = await Process.run('sh', ['-c', command], environment: {'HOME': home.path});
      expect(run.exitCode, 0, reason: '${run.stderr}');
    }

    final file = File('${home.path}/.ssh/authorized_keys');
    expect(file.readAsLinesSync(), ["ssh-ed25519 AAAAC3Nza key it's mine"]);
    final modes = await Process.run('stat', ['-c', '%a', '${home.path}/.ssh', file.path]);
    expect((modes.stdout as String).trim().split('\n'), ['700', '600']);
  });
}
