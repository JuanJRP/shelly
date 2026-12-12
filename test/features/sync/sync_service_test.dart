import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/failure.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/sync/application/sync_service.dart';
import 'package:shelly/features/sync/domain/sync.dart';
import 'package:shelly/features/sync/infrastructure/sync_infrastructure.dart';
import 'package:shelly/features/vault/domain/merge.dart';

import '../../support/memory_vault_store.dart';
import '../../support/test_dependencies.dart';

typedef Device = ({MemoryVaultStore vault, SyncService sync});

void main() {
  late MemoryFolder folder;
  var now = DateTime(2026);
  const sharedFolder = FolderTarget(uri: 'memory', name: 'Sync');

  Device device() {
    final vault = MemoryVaultStore(clock: () => now);
    final sync = SyncService(
      vault: vault,
      openBackend: (target) async => Ok(_MemoryBackend(folder)),
      crypto: const Argon2SyncCrypto(),
      state: MemorySyncState(),
      clock: () => now,
    );
    return (vault: vault, sync: sync);
  }

  void tick() => now = now.add(const Duration(seconds: 1));

  setUp(() => folder = MemoryFolder());

  test('two devices share records and deletions through the folder', () async {
    final phone = device();
    final tablet = device();
    await phone.vault.put('hosts', 'a', {'alias': 'web'});
    okValue(await phone.sync.enable(sharedFolder, 'correct horse'));

    expect(await tablet.sync.enable(sharedFolder, 'wrong password'), isA<Err<SyncSettings>>());
    tick();
    await tablet.vault.put('hosts', 'b', {'alias': 'db'});
    okValue(await tablet.sync.enable(sharedFolder, 'correct horse'));
    expect(tablet.vault.collections['hosts']!.keys, unorderedEquals(['a', 'b']));

    tick();
    await phone.vault.remove('hosts', 'a');
    okValue(await phone.sync.syncNow());
    okValue(await tablet.sync.syncNow());
    expect(tablet.vault.collections['hosts']!.keys, ['b']);
    expect(phone.vault.collections['hosts']!.keys, ['b']);
  });

  test('the synced file does not contain the data in clear', () async {
    final phone = device();
    await phone.vault.put('hosts', 'a', {'alias': 'secret-host.example.com'});
    okValue(await phone.sync.enable(sharedFolder, 'correct horse'));

    final file = folder.files[syncFileName]!;
    expect(latin1.decode(file), isNot(contains('secret-host')));
    expect(latin1.decode(file.sublist(0, 4)), 'SHLS');
  });

  test('a password changed on one device is asked for on the other', () async {
    final phone = device();
    final tablet = device();
    okValue(await phone.sync.enable(sharedFolder, 'correct horse'));
    okValue(await tablet.sync.enable(sharedFolder, 'correct horse'));

    expect(await phone.sync.changePassword('battery staple', 'battery staple'), isA<Ok<void>>());
    expect(
      await tablet.sync.syncNow(),
      isA<Err<SyncSettings>>().having((e) => e.failure, 'failure', isA<PasswordChangedFailure>()),
    );
    okValue(await tablet.sync.unlockWithNewPassword('battery staple'));
  });

  test('does not rewrite the file when nothing changed', () async {
    final phone = device();
    await phone.vault.put('hosts', 'a', {'alias': 'web'});
    okValue(await phone.sync.enable(sharedFolder, 'correct horse'));
    final written = folder.files[syncFileName];

    tick();
    okValue(await phone.sync.syncNow());
    expect(identical(folder.files[syncFileName], written), isTrue);
  });

  test('restoring a version brings back its records and drops later ones', () async {
    final phone = device();
    await phone.vault.put('hosts', 'a', {'alias': 'web'});
    okValue(await phone.sync.enable(sharedFolder, 'correct horse'));
    final version = (time: now, file: folder.files[syncFileName]!);

    tick();
    await phone.vault.remove('hosts', 'a');
    await phone.vault.put('hosts', 'b', {'alias': 'db'});
    okValue(await phone.sync.syncNow());
    tick();

    okValue(await phone.sync.restore(version));
    expect(phone.vault.collections['hosts'], {
      'a': {'alias': 'web'},
    });
  });

  test('parses SSH Git URLs', () {
    expect(parseGitUrl('git@github.com:me/vault.git'), (
      user: 'git',
      host: 'github.com',
      port: 22,
      path: 'me/vault.git',
    ));
    expect(parseGitUrl('ssh://deploy@example.com:2222/srv/vault.git'), (
      user: 'deploy',
      host: 'example.com',
      port: 2222,
      path: '/srv/vault.git',
    ));
    expect(parseGitUrl('https://github.com/me/vault.git'), isNull);
  });

  test('newer change wins and a deletion wins a tie', () {
    final merged = mergeSnapshots(
      {
        'hosts': {
          'a': {
            'updatedAt': 2,
            'deleted': false,
            'data': {'v': 'local'},
          },
          'b': {
            'updatedAt': 5,
            'deleted': false,
            'data': {'v': 'local'},
          },
        },
      },
      {
        'hosts': {
          'a': {
            'updatedAt': 3,
            'deleted': false,
            'data': {'v': 'remote'},
          },
          'b': {'updatedAt': 5, 'deleted': true},
        },
      },
    );
    expect(merged['hosts']!['a']!['data'], {'v': 'remote'});
    expect(merged['hosts']!['b']!['deleted'], isTrue);
  });
}

class _MemoryBackend implements SyncBackend {
  _MemoryBackend(this._folder);

  final MemoryFolder _folder;

  @override
  Future<Result<Uint8List?>> read() async => Ok(_folder.files[syncFileName]);

  @override
  Future<Result<void>> write(Uint8List bytes) async {
    _folder.files[syncFileName] = bytes;
    return const Ok(null);
  }
}
