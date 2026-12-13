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

HostDraft draft({String alias = '', String address = 'nas.lan', String port = '22', String? groupId}) => (
  alias: alias,
  address: address,
  port: port,
  username: '',
  groupId: groupId,
  identityId: null,
  startupCommand: '',
  tags: '',
  jumpHostId: null,
  proxy: '',
  agentForwarding: false,
  mosh: false,
  telnet: false,
  terminalTheme: null,
  terminalFont: null,
  encoding: null,
  environment: '',
);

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

    test('editing keeps the detected system unless the address changes', () async {
      final created = okValue(await SaveHost(hosts)(draft())).copyWith(system: 'debian');
      okValue(await hosts.save(created));

      expect(okValue(await SaveHost(hosts)(draft(alias: 'nas'), existing: created)).system, 'debian');
      expect(okValue(await SaveHost(hosts)(draft(address: 'pi.lan'), existing: created)).system, isNull);
    });

    test('a form opened before the system was detected does not erase it', () async {
      final opened = okValue(await SaveHost(hosts)(draft()));
      okValue(await hosts.save(opened.copyWith(system: 'debian')));

      expect(okValue(await SaveHost(hosts)(draft(alias: 'nas'), existing: opened)).system, 'debian');
    });

    test('editing keeps the id and saves the jump host and proxy', () async {
      final created = okValue(await SaveHost(hosts)(draft()));
      final edit = draft(alias: 'nas', port: '2222');

      final edited = okValue(
        await SaveHost(hosts)((
          alias: edit.alias,
          address: edit.address,
          port: edit.port,
          username: edit.username,
          groupId: edit.groupId,
          identityId: edit.identityId,
          startupCommand: edit.startupCommand,
          tags: edit.tags,
          jumpHostId: 'bastion',
          proxy: ' socks5://10.0.0.1:1080 ',
          agentForwarding: true,
          mosh: false,
          telnet: false,
          terminalTheme: 'paper',
          terminalFont: null,
          encoding: 'latin1',
          environment: 'LANG=es_ES.UTF-8\nTZ=Europe/Madrid',
        ), existing: created),
      );

      expect(edited.id, created.id);
      expect(edited.port.value, 2222);
      expect(edited.jumpHostId, 'bastion');
      expect(edited.proxy, 'socks5://10.0.0.1:1080');
      expect(edited.agentForwarding, isTrue);
      expect(edited.terminalTheme, 'paper');
      expect(edited.encoding, 'latin1');
      expect(edited.environment, {'LANG': 'es_ES.UTF-8', 'TZ': 'Europe/Madrid'});
      expect(parseEnvironment('1BAD=x'), isNull);
      expect(okValue(await hosts.getAll()), hasLength(1));
    });

    test('rejects a proxy it cannot use', () async {
      final d = draft();
      final result = await SaveHost(hosts)((
        alias: d.alias,
        address: d.address,
        port: d.port,
        username: d.username,
        groupId: d.groupId,
        identityId: d.identityId,
        startupCommand: d.startupCommand,
        tags: d.tags,
        jumpHostId: null,
        proxy: 'ftp://proxy',
        agentForwarding: false,
        mosh: false,
        telnet: false,
        terminalTheme: null,
        terminalFont: null,
        encoding: null,
        environment: '',
      ));
      expect(((result as Err).failure as ValidationFailure).field, 'proxy');
    });

    test('rejects Mosh together with a jump host', () async {
      final d = draft();
      final result = await SaveHost(hosts)((
        alias: d.alias,
        address: d.address,
        port: d.port,
        username: d.username,
        groupId: d.groupId,
        identityId: d.identityId,
        startupCommand: d.startupCommand,
        tags: d.tags,
        jumpHostId: 'bastion',
        proxy: '',
        agentForwarding: false,
        mosh: true,
        telnet: false,
        terminalTheme: null,
        terminalFont: null,
        encoding: null,
        environment: '',
      ));
      expect(((result as Err).failure as ValidationFailure).field, 'mosh');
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
