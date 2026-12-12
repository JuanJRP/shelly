import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/failure.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/connection/application/use_cases/connect_to_host.dart';
import 'package:shelly/features/connection/domain/services/ssh_connector.dart';
import 'package:shelly/features/connection/infrastructure/vault_known_host_repository.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';
import 'package:shelly/features/hosts/domain/value_objects/hostname.dart';

import '../../../support/memory_vault_store.dart';

class FakeShell implements ShellSession {
  @override
  Stream<List<int>> get output => const Stream.empty();
  @override
  Future<void> get done => Future.value();
  @override
  void write(List<int> data) {}
  @override
  void resize(int columns, int rows) {}
  @override
  void close() {}
}

/// Presents [fingerprint] as the server's host key and connects only if it is accepted.
class FakeConnector implements SshConnector {
  String fingerprint = 'SHA256:first';

  @override
  Future<Result<ShellSession>> connect({
    required String address,
    required int port,
    required String username,
    required int columns,
    required int rows,
    required Future<bool> Function(PresentedHostKey key) verifyHostKey,
    required Future<String?> Function() askPassword,
  }) async => await verifyHostKey((keyType: 'ssh-ed25519', fingerprint: fingerprint))
      ? Ok(FakeShell())
      : const Err(CancelledFailure());
}

void main() {
  final host = Host(id: 'h', alias: 'nas', address: okValue(Hostname.create('nas.lan')));
  late FakeConnector connector;
  late ConnectToHost connect;
  late List<HostKeyPrompt> prompts;
  late bool answer;

  Future<Result<ShellSession>> run() => connect(
    host,
    username: 'admin',
    columns: 80,
    rows: 24,
    confirmHostKey: (prompt) async {
      prompts.add(prompt);
      return answer;
    },
    askPassword: () async => 'secret',
  );

  setUp(() {
    connector = FakeConnector();
    connect = ConnectToHost(connector, VaultKnownHostRepository(MemoryVaultStore()));
    prompts = [];
    answer = true;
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
}
