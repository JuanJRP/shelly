import 'package:flutter_riverpod/misc.dart';

import '../features/hosts/application/hosts_providers.dart';
import '../features/hosts/infrastructure/vault_group_repository.dart';
import '../features/hosts/infrastructure/vault_host_repository.dart';
import '../features/vault/application/vault_providers.dart';
import '../features/vault/domain/vault_store.dart';

List<Override> dependencies(VaultStore vaultStore) => [
  vaultStoreProvider.overrideWithValue(vaultStore),
  hostRepositoryProvider.overrideWith((ref) => VaultHostRepository(ref.watch(vaultStoreProvider))),
  groupRepositoryProvider.overrideWith((ref) => VaultGroupRepository(ref.watch(vaultStoreProvider))),
];
