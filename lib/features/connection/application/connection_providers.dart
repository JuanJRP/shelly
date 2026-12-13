import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../hosts/application/hosts_providers.dart';
import '../../keys/application/keys_providers.dart';
import '../../vault/application/vault_providers.dart';
import '../domain/repositories/known_host_repository.dart';
import '../domain/repositories/port_forward_repository.dart';
import '../domain/services/ssh_connector.dart';
import 'use_cases/connect_to_host.dart';
import 'use_cases/port_forwards.dart';

// Implementations are bound in app/dependencies.dart.
final sshConnectorProvider = Provider<SshConnector>(
  (_) => throw UnimplementedError('sshConnectorProvider must be overridden'),
);
final knownHostRepositoryProvider = Provider<KnownHostRepository>(
  (_) => throw UnimplementedError('knownHostRepositoryProvider must be overridden'),
);
final portForwardRepositoryProvider = Provider<PortForwardRepository>(
  (_) => throw UnimplementedError('portForwardRepositoryProvider must be overridden'),
);

final connectToHostProvider = Provider(
  (ref) => ConnectToHost(
    ref.watch(sshConnectorProvider),
    ref.watch(knownHostRepositoryProvider),
    ref.watch(identityRepositoryProvider),
    ref.watch(sshKeyRepositoryProvider),
    ref.watch(hostRepositoryProvider),
    ref.watch(groupRepositoryProvider),
    onHostUpdated: () => ref.read(vaultRevisionProvider.notifier).bump(),
  ),
);

final loadPortForwardsProvider = Provider((ref) => LoadPortForwards(ref.watch(portForwardRepositoryProvider)));
final savePortForwardProvider = Provider((ref) => SavePortForward(ref.watch(portForwardRepositoryProvider)));
final startPortForwardsProvider = Provider((ref) => StartPortForwards(ref.watch(loadPortForwardsProvider)));
