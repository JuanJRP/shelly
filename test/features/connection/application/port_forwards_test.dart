import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/failure.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/connection/application/use_cases/port_forwards.dart';
import 'package:shelly/features/connection/domain/entities/port_forward_rule.dart';
import 'package:shelly/features/connection/infrastructure/vault_port_forward_repository.dart';

import '../../../support/memory_vault_store.dart';

PortForwardDraft draft({
  ForwardType type = ForwardType.local,
  String bindPort = '8080',
  String destinationHost = 'db',
  String destinationPort = '5432',
}) => (
  type: type,
  bindAddress: '',
  bindPort: bindPort,
  destinationHost: destinationHost,
  destinationPort: destinationPort,
);

void main() {
  late VaultPortForwardRepository repository;

  setUp(() => repository = VaultPortForwardRepository(MemoryVaultStore()));

  test('saves a rule and loads only the ones of its host, by port', () async {
    final save = SavePortForward(repository);
    await save('web', draft(bindPort: '9000'));
    await save('web', draft(type: ForwardType.dynamic, bindPort: '1080', destinationHost: '', destinationPort: ''));
    await save('other', draft());

    final rules = (await LoadPortForwards(repository)('web') as Ok<List<PortForwardRule>>).value;

    expect(rules.map(describeForward), ['Dinámico (SOCKS) 1080', 'Local 9000 → db:5432']);
    expect(rules.first.bindAddress, '127.0.0.1');
  });

  test('rejects a bad port and a missing destination', () async {
    final save = SavePortForward(repository);

    expect(((await save('web', draft(bindPort: '0'))) as Err).failure, isA<ValidationFailure>());
    expect(
      (((await save('web', draft(destinationHost: ' '))) as Err).failure as ValidationFailure).field,
      'destinationHost',
    );
    expect(
      (((await save('web', draft(type: ForwardType.remote, destinationPort: 'x'))) as Err).failure as ValidationFailure)
          .field,
      'destinationPort',
    );
  });
}
