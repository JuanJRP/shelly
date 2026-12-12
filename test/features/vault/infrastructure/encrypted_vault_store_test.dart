import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/failure.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/vault/infrastructure/encrypted_vault_store.dart';
import 'package:shelly/features/vault/infrastructure/vault_key_source.dart';

class MemoryKeySource implements VaultKeySource {
  List<int>? key;

  @override
  Future<List<int>?> read() async => key;

  @override
  Future<void> write(List<int> key) async => this.key = key;
}

T okValue<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => throw TestFailure('Expected Ok, got $failure'),
};

void main() {
  late Directory dir;
  late File file;
  late MemoryKeySource keys;

  EncryptedVaultStore openStore() => EncryptedVaultStore(file: file, keySource: keys);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('vault_test');
    file = File('${dir.path}/vault.bin');
    keys = MemoryKeySource();
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('data written by one instance is read back by another', () async {
    okValue(await openStore().put('hosts', 'a', {'alias': 'pc-escritorio', 'port': 22}));

    final hosts = okValue(await openStore().readCollection('hosts'));

    expect(hosts, {
      'a': {'alias': 'pc-escritorio', 'port': 22},
    });
  });

  test('file on disk does not contain the data in clear', () async {
    okValue(await openStore().put('hosts', 'a', {'alias': 'pc-escritorio'}));

    final raw = latin1.decode(file.readAsBytesSync());

    expect(raw.startsWith('SHLY'), isTrue);
    expect(raw, isNot(contains('pc-escritorio')));
  });

  test('removed records are hidden', () async {
    final store = openStore();
    okValue(await store.put('hosts', 'a', {'alias': 'x'}));
    okValue(await store.remove('hosts', 'a'));

    expect(okValue(await openStore().readCollection('hosts')), isEmpty);
  });

  test('wrong key fails without touching the file', () async {
    okValue(await openStore().put('hosts', 'a', {'alias': 'x'}));
    final before = file.readAsBytesSync();
    keys.key = List.filled(32, 7);

    final result = await openStore().put('hosts', 'b', {'alias': 'y'});

    expect(result, isA<Err<void>>());
    expect((result as Err).failure, isA<StorageFailure>());
    expect(file.readAsBytesSync(), before);
  });

  test('missing key with an existing file fails instead of creating a new key', () async {
    okValue(await openStore().put('hosts', 'a', {'alias': 'x'}));
    keys.key = null;

    final result = await openStore().readCollection('hosts');

    expect(result, isA<Err<Map<String, Object?>>>());
    expect(keys.key, isNull);
  });

  test('concurrent writes are all kept', () async {
    final store = openStore();
    await Future.wait([
      for (var i = 0; i < 20; i++) store.put('snippets', '$i', {'n': i}),
    ]);

    expect(okValue(await openStore().readCollection('snippets')), hasLength(20));
  });
}
