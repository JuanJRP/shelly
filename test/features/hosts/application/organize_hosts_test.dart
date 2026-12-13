import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/hosts/application/use_cases/load_host_list.dart';
import 'package:shelly/features/hosts/application/use_cases/organize_hosts.dart';
import 'package:shelly/features/hosts/application/use_cases/save_host.dart';
import 'package:shelly/features/hosts/domain/cloud_inventory.dart';
import 'package:shelly/features/hosts/domain/entities/group.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';
import 'package:shelly/features/hosts/domain/host_imports.dart';
import 'package:shelly/features/hosts/domain/value_objects/hostname.dart';
import 'package:shelly/features/hosts/infrastructure/vault_host_repository.dart';

import '../../../support/memory_vault_store.dart';

Host host(String alias, {List<String> tags = const [], String? username}) =>
    Host(id: alias, alias: alias, address: okValue(Hostname.create('$alias.lan')), tags: tags, username: username);

void main() {
  test('reads concrete hosts from an ssh config', () {
    const config = '''
# home
Host nas backup
  HostName nas.lan
  User admin
  Port 2222
Host *
  User nobody
Host pi
  hostname=raspberrypi.local
  User pi
  User ignored
Match host foo
  User x
''';
    expect(parseSshConfig(config), [
      (alias: 'nas', address: 'nas.lan', port: 2222, username: 'admin'),
      (alias: 'backup', address: 'nas.lan', port: 2222, username: 'admin'),
      (alias: 'pi', address: 'raspberrypi.local', port: 22, username: 'pi'),
    ]);
  });

  test('importing twice adds the hosts once', () async {
    final hosts = VaultHostRepository(MemoryVaultStore());
    const config = 'Host nas\n  HostName nas.lan\nHost bad\n  HostName "has space"\n';
    expect(okValue(await ImportHosts(hosts)(HostImportFormat.sshConfig, config)), (added: 1, skipped: 1));
    expect(okValue(await ImportHosts(hosts)(HostImportFormat.sshConfig, config)), (added: 0, skipped: 2));
  });

  test('a cloud import checks the required fields, then adds what the account lists', () async {
    final hosts = VaultHostRepository(MemoryVaultStore());
    final cloud = ImportFromCloud(_FakeInventory(), ImportHosts(hosts));
    final missing = await cloud(CloudProvider.aws, {'accessKey': 'AK', 'secretKey': 's'});
    expect(missing, isA<Err<ImportSummary>>());
    expect(okValue(await cloud(CloudProvider.digitalOcean, {'token': 't'})), (added: 1, skipped: 0));
  });

  test('hosts take what they leave empty from their group', () {
    const group = Group(id: 'g', name: 'Trabajo', username: 'deploy', startupCommand: 'tmux a');
    final merged = withGroupDefaults(host('api', username: 'root'), group);
    expect(merged.username, 'root');
    expect(merged.startupCommand, 'tmux a');
  });

  test('filters by text and tag, and lists tags', () {
    final sections = [
      (
        group: null,
        hosts: [
          host('nas', tags: ['casa']),
          host('api', tags: ['trabajo', 'prod']),
        ],
      ),
    ];
    expect(filterHostSections(sections, query: 'PROD').single.hosts.single.alias, 'api');
    expect(filterHostSections(sections, tag: 'casa').single.hosts.single.alias, 'nas');
    expect(filterHostSections(sections, query: 'zzz'), isEmpty);
    expect(hostTags(sections), ['casa', 'prod', 'trabajo']);
    expect(parseTags('Casa, lab  casa'), ['casa', 'lab']);
  });
}

class _FakeInventory implements CloudInventory {
  @override
  Future<Result<List<ImportedHost>>> list(CloudProvider provider, Map<String, String> credentials) async =>
      const Ok([(alias: 'web-1', address: '203.0.113.7', port: 22, username: 'root')]);
}
