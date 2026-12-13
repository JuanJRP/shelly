import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';
import 'package:shelly/features/hosts/domain/value_objects/hostname.dart';
import 'package:shelly/features/hosts/domain/value_objects/port.dart';
import 'package:shelly/features/hosts/infrastructure/vault_host_repository.dart';

import '../../../support/memory_vault_store.dart';

void main() {
  test('host survives a save and load round trip', () async {
    final repository = VaultHostRepository(MemoryVaultStore());
    final host = Host(
      id: 'h1',
      alias: 'nas',
      address: okValue(Hostname.create('nas.lan')),
      port: okValue(Port.create(2222)),
      username: 'admin',
      groupId: 'g1',
      tags: ['casa'],
    );

    okValue(await repository.save(host));

    expect(okValue(await repository.getAll()), [host]);
  });

  test('keeps the detected system and loads older hosts without one', () async {
    final store = MemoryVaultStore();
    final repository = VaultHostRepository(store);
    final host = Host(id: 'h1', alias: 'pi', address: okValue(Hostname.create('pi.lan')), system: 'raspberrypi');
    okValue(await repository.save(host));
    expect(okValue(await repository.getAll()), [host]);

    final data = hostToData(host)..remove('system');
    expect(okValue(hostFromData('h1', data)).system, isNull);
  });
}
