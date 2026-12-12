import 'package:flutter_riverpod/misc.dart';

import '../features/connection/application/connection_providers.dart';
import '../features/connection/infrastructure/dartssh2_connector.dart';
import '../features/connection/infrastructure/vault_known_host_repository.dart';
import '../features/hosts/application/hosts_providers.dart';
import '../features/hosts/infrastructure/vault_group_repository.dart';
import '../features/hosts/infrastructure/vault_host_repository.dart';
import '../features/keys/application/keys_providers.dart';
import '../features/keys/infrastructure/dartssh2_key_tool.dart';
import '../features/keys/infrastructure/vault_key_repositories.dart';
import '../features/vault/application/vault_providers.dart';
import '../features/vault/domain/vault_store.dart';

List<Override> dependencies(VaultStore vaultStore) => [
  vaultStoreProvider.overrideWithValue(vaultStore),
  hostRepositoryProvider.overrideWith((ref) => VaultHostRepository(ref.watch(vaultStoreProvider))),
  groupRepositoryProvider.overrideWith((ref) => VaultGroupRepository(ref.watch(vaultStoreProvider))),
  knownHostRepositoryProvider.overrideWith((ref) => VaultKnownHostRepository(ref.watch(vaultStoreProvider))),
  sshConnectorProvider.overrideWithValue(const DartSsh2Connector()),
  sshKeyRepositoryProvider.overrideWith((ref) => VaultSshKeyRepository(ref.watch(vaultStoreProvider))),
  identityRepositoryProvider.overrideWith((ref) => VaultIdentityRepository(ref.watch(vaultStoreProvider))),
  sshKeyToolProvider.overrideWithValue(const DartSsh2KeyTool()),
];
