import 'dart:convert';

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
  const sharedFolder = (uri: 'memory', name: 'Sync');

  Device device() {
    final vault = MemoryVaultStore(clock: () => now);
    final sync = SyncService(
      vault: vault,
      folders: folder,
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
