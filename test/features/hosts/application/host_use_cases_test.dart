import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/failure.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/hosts/application/use_cases/load_host_list.dart';
import 'package:shelly/features/hosts/application/use_cases/save_host.dart';
import 'package:shelly/features/hosts/domain/entities/group.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';
import 'package:shelly/features/hosts/infrastructure/vault_group_repository.dart';
import 'package:shelly/features/hosts/infrastructure/vault_host_repository.dart';

import '../../../support/memory_vault_store.dart';

HostDraft draft({String alias = '', String address = 'nas.lan', String port = '22', String? groupId}) =>
    (alias: alias, address: address, port: port, username: '', groupId: groupId, identityId: null);

void main() {
  late VaultHostRepository hosts;
  late VaultGroupRepository groups;

  setUp(() {
    final store = MemoryVaultStore();
    hosts = VaultHostRepository(store);
    groups = VaultGroupRepository(store);
  });

  group('SaveHost', () {
    test('rejects an invalid port or address with the offending field', () async {
      final badPort = await SaveHost(hosts)(draft(port: '70000'));
      final notNumber = await SaveHost(hosts)(draft(port: 'ssh'));
      final badAddress = await SaveHost(hosts)(draft(address: 'my host'));

      for (final (result, field) in [(badPort, 'port'), (notNumber, 'port'), (badAddress, 'address')]) {
        expect(((result as Err).failure as ValidationFailure).field, field);
      }
      expect(okValue(await hosts.getAll()), isEmpty);
    });

    test('uses the address as alias when the alias is blank', () async {
      final host = okValue(await SaveHost(hosts)(draft(alias: '  ')));

      expect(host.alias, 'nas.lan');
    });

    test('editing keeps the fields the form does not show', () async {
      final created = okValue(await SaveHost(hosts)(draft()));
      okValue(await hosts.save(created.copyWith(startupCommand: 'tmux a', tags: ['casa'])));
      final existing = okValue(await hosts.getAll()).single;

      final edited = okValue(
        await SaveHost(hosts)(
          draft(alias: 'nas', port: '2222'),
          existing: existing,
        ),
      );

      expect(edited.id, created.id);
      expect(edited.port.value, 2222);
      expect(edited.startupCommand, 'tmux a');
      expect(edited.tags, ['casa']);
      expect(okValue(await hosts.getAll()), hasLength(1));
    });
  });

  test('LoadHostList sorts groups and hosts and puts ungrouped hosts last', () async {
    okValue(await groups.save(const Group(id: 'w', name: 'Trabajo')));
    okValue(await groups.save(const Group(id: 'c', name: 'casa')));
    okValue(await groups.save(const Group(id: 'e', name: 'Vacío')));
    for (final (alias, groupId) in [
      ('nas', 'c'),
      ('pc', 'c'),
      ('api', 'w'),
      ('suelto', null),
      ('huérfano', 'borrado'),
    ]) {
      okValue(await SaveHost(hosts)(draft(alias: alias, groupId: groupId)));
    }

    final sections = okValue(await LoadHostList(hosts, groups)());

    String describe(({Group? group, List<Host> hosts}) s) =>
        '${s.group?.name ?? '-'}: ${s.hosts.map((h) => h.alias).join(',')}';
    expect(sections.map(describe), ['casa: nas,pc', 'Trabajo: api', '-: huérfano,suelto']);
  });
}
