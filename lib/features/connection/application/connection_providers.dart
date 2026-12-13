import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../hosts/application/hosts_providers.dart';
import '../../keys/application/keys_providers.dart';
import '../domain/repositories/known_host_repository.dart';
import '../domain/services/ssh_connector.dart';
import 'use_cases/connect_to_host.dart';

// Implementations are bound in app/dependencies.dart.
final sshConnectorProvider = Provider<SshConnector>(
  (_) => throw UnimplementedError('sshConnectorProvider must be overridden'),
);
final knownHostRepositoryProvider = Provider<KnownHostRepository>(
  (_) => throw UnimplementedError('knownHostRepositoryProvider must be overridden'),
);

final connectToHostProvider = Provider(
  (ref) => ConnectToHost(
    ref.watch(sshConnectorProvider),
    ref.watch(knownHostRepositoryProvider),
    ref.watch(identityRepositoryProvider),
    ref.watch(sshKeyRepositoryProvider),
    ref.watch(hostRepositoryProvider),
    ref.watch(groupRepositoryProvider),
  ),
);
