import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/failure.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/connection/application/use_cases/connect_to_host.dart';
import 'package:shelly/features/connection/domain/entities/port_forward_rule.dart';
import 'package:shelly/features/connection/domain/services/ssh_connector.dart';
import 'package:shelly/features/connection/infrastructure/vault_known_host_repository.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';
import 'package:shelly/features/hosts/domain/value_objects/hostname.dart';
import 'package:shelly/features/hosts/domain/value_objects/proxy.dart';
import 'package:shelly/features/hosts/infrastructure/vault_group_repository.dart';
import 'package:shelly/features/hosts/infrastructure/vault_host_repository.dart';
import 'package:shelly/features/keys/domain/entities/identity.dart';
import 'package:shelly/features/keys/domain/entities/ssh_key.dart';
import 'package:shelly/features/keys/infrastructure/vault_key_repositories.dart';

import '../../../support/memory_vault_store.dart';

class FakeShell implements ShellSession {
  @override
  Stream<List<int>> get output => const Stream.empty();
  @override
  Future<void> get done => Future.value();

  @override
  int? get exitCode => 0;
  @override
  void write(List<int> data) {}
  @override
  void resize(int columns, int rows) {}
  @override
  Future<Result<void>> startForward(PortForwardRule rule) async => const Ok(null);
  @override
  Future<Duration?> ping() async => null;

  @override
  void close() {}
}

/// Presents [fingerprint] as each server's host key and connects only if every one is accepted.
class FakeConnector implements SshConnector {
  String fingerprint = 'SHA256:first';
  List<SshHop> route = [];
  ProxyEndpoint? proxy;
  List<String> forwardedAgentKeys = [];
  List<String?> passwords = [];
  String? systemInfo;

  String get username => route.last.username;
  List<String> get privateKeys => [for (final key in route.last.keys) key.privateKey];

  @override
  Future<Result<ShellSession>> telnet({
    required String address,
    required int port,
    required int columns,
    required int rows,
  }) async => const Err(ConnectionFailure('not used'));

  @override
  Future<Result<RemoteFiles>> openFiles({required List<SshHop> route, ProxyEndpoint? proxy}) async =>
      const Err(ConnectionFailure('not used'));

  @override
  Future<Result<ShellSession>> connect({
    required List<SshHop> route,
    ProxyEndpoint? proxy,
    List<String> forwardedAgentKeys = const [],
    bool mosh = false,
    Map<String, String> environment = const {},
    required int columns,
    required int rows,
    Future<void> Function(String output)? onSystemInfo,
  }) async {
    this.route = route;
    this.forwardedAgentKeys = forwardedAgentKeys;
    this.proxy = proxy;
    for (final hop in route) {
      if (!await hop.verifyHostKey((keyType: 'ssh-ed25519', fingerprint: fingerprint))) {
        return const Err(CancelledFailure());
      }
    }
    passwords = [await route.last.askPassword(), await route.last.askPassword()];
    if (systemInfo case final info?) await onSystemInfo?.call(info);
    return Ok(FakeShell());
  }
}

void main() {
  final host = Host(id: 'h', alias: 'nas', address: okValue(Hostname.create('nas.lan')));
  late FakeConnector connector;
  late ConnectToHost connect;
  late List<HostKeyPrompt> prompts;
  late bool answer;
  late MemoryVaultStore store;
  late int hostUpdates;

  Future<Result<ShellSession>> run() => connect(
    host,
    columns: 80,
    rows: 24,
    askUsername: (_) async => 'admin',
    confirmHostKey: (_, prompt) async {
      prompts.add(prompt);
      return answer;
    },
    askPassword: (_) async => 'secret',
  );

  setUp(() {
    connector = FakeConnector();
    store = MemoryVaultStore();
    connect = ConnectToHost(
      connector,
      VaultKnownHostRepository(store),
      VaultIdentityRepository(store),
      VaultSshKeyRepository(store),
      VaultHostRepository(store),
      VaultGroupRepository(store),
      onHostUpdated: () => hostUpdates++,
    );
    hostUpdates = 0;
    prompts = [];
    answer = true;
  });

  test('saves the system the server reports on the stored host', () async {
    final hosts = VaultHostRepository(store);
    okValue(await hosts.save(host.copyWith(alias: 'renamed')));
    connector.systemInfo = 'ID=debian\n';

    await run();

    expect(okValue(await hosts.getAll()).single, host.copyWith(alias: 'renamed', system: 'debian'));
    expect(hostUpdates, 1);

    await run();
    expect(hostUpdates, 1);
  });

  test('does not bring back a host deleted while connecting', () async {
    connector.systemInfo = 'ID=debian\n';

    await run();

    expect(okValue(await VaultHostRepository(store).getAll()), isEmpty);
  });

  test('asks on first contact and remembers the trusted key', () async {
    expect(await run(), isA<Ok<ShellSession>>());
    expect(await run(), isA<Ok<ShellSession>>());

    expect(prompts, hasLength(1));
    expect(prompts.single.previousFingerprint, isNull);
  });

  test('a rejected key is not remembered and the connection is cancelled', () async {
    answer = false;

    expect((await run() as Err).failure, isA<CancelledFailure>());
    expect(await run(), isA<Err<ShellSession>>());
    expect(prompts, hasLength(2));
  });

  test('a changed key asks again showing the remembered one', () async {
    await run();
    connector.fingerprint = 'SHA256:second';
    answer = false;

    expect(await run(), isA<Err<ShellSession>>());
    expect(prompts.last.previousFingerprint, 'SHA256:first');
    expect(prompts.last.presented.fingerprint, 'SHA256:second');

    connector.fingerprint = 'SHA256:first';
    expect(await run(), isA<Ok<ShellSession>>());
    expect(prompts, hasLength(2));
  });

  test('uses the identity username, key and saved password, then asks', () async {
    const key = SshKey(
      id: 'k',
      name: 'deploy',
      type: KeyType.ed25519,
      publicKey: 'ssh-ed25519 AAAA',
      privateKey: 'PEM',
      fingerprint: 'SHA256:k',
    );
    await VaultSshKeyRepository(store).save(key);
    await VaultIdentityRepository(
      store,
    ).save(const Identity(id: 'i', name: 'deploy', username: 'deploy', keyId: 'k', password: 'saved'));
    final targets = <String>[];

    await connect(
      host.copyWith(identityId: 'i'),
      columns: 80,
      rows: 24,
      askUsername: (_) async => fail('username comes from the identity'),
      confirmHostKey: (_, _) async => true,
      askPassword: (target) async {
        targets.add(target);
        return 'typed';
      },
    );

    expect(connector.username, 'deploy');
    expect(connector.privateKeys, ['PEM']);
    expect(connector.passwords, ['saved', 'typed']);
    expect(targets, ['deploy@nas.lan']);
  });

  test('offers the agent keys after the identity key and forwards them only when asked', () async {
    SshKey key(String id, {bool inAgent = false}) => SshKey(
      id: id,
      name: id,
      type: KeyType.ed25519,
      publicKey: 'ssh-ed25519 $id',
      privateKey: 'PEM-$id',
      fingerprint: 'SHA256:$id',
      inAgent: inAgent,
    );
    final keys = VaultSshKeyRepository(store);
    await keys.save(key('own', inAgent: true));
    await keys.save(key('github', inAgent: true));
    await keys.save(key('unused'));
    await VaultIdentityRepository(store).save(const Identity(id: 'i', name: 'i', username: 'u', keyId: 'own'));

    await connect(
      host.copyWith(identityId: 'i'),
      columns: 80,
      rows: 24,
      askUsername: (_) async => null,
      confirmHostKey: (_, _) async => true,
      askPassword: (_) async => null,
    );
    expect(connector.privateKeys, ['PEM-own', 'PEM-github']);
    expect(connector.forwardedAgentKeys, isEmpty);

    await connect(
      host.copyWith(identityId: 'i', agentForwarding: true),
      columns: 80,
      rows: 24,
      askUsername: (_) async => null,
      confirmHostKey: (_, _) async => true,
      askPassword: (_) async => null,
    );
    expect(connector.forwardedAgentKeys, unorderedEquals(['PEM-own', 'PEM-github']));
  });

  test('goes through the jump hosts in order, with the proxy of the first', () async {
    final hosts = VaultHostRepository(store);
    Host server(String id, {String? jump, String? proxy}) =>
        Host(id: id, alias: id, address: okValue(Hostname.create('$id.lan')), jumpHostId: jump, proxy: proxy);
    await hosts.save(server('edge', proxy: 'socks5://10.0.0.1:1080'));
    await hosts.save(server('bastion', jump: 'edge'));

    final result = await connect(
      server('api', jump: 'bastion'),
      columns: 80,
      rows: 24,
      askUsername: (alias) async => 'u-$alias',
      confirmHostKey: (_, _) async => true,
      askPassword: (_) async => null,
    );

    expect(result, isA<Ok<ShellSession>>());
    expect([for (final hop in connector.route) hop.address], ['edge.lan', 'bastion.lan', 'api.lan']);
    expect([for (final hop in connector.route) hop.username], ['u-edge', 'u-bastion', 'u-api']);
    expect(connector.proxy, (kind: ProxyKind.socks5, host: '10.0.0.1', port: 1080, username: null, password: null));
  });

  test('a jump loop is refused', () async {
    final hosts = VaultHostRepository(store);
    final a = Host(id: 'a', alias: 'a', address: okValue(Hostname.create('a')), jumpHostId: 'b');
    await hosts.save(a);
    await hosts.save(Host(id: 'b', alias: 'b', address: okValue(Hostname.create('b')), jumpHostId: 'a'));

    final result = await connect(
      a,
      columns: 80,
      rows: 24,
      askUsername: (_) async => 'u',
      confirmHostKey: (_, _) async => true,
      askPassword: (_) async => null,
    );
    expect((result as Err).failure.message, contains('ciclo'));
  });
}
