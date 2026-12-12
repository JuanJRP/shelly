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
import '../features/security/application/security_providers.dart';
import '../features/security/domain/repositories/security_settings_repository.dart';
import '../features/security/domain/services/security_services.dart';
import '../features/security/infrastructure/secure_storage_security.dart';
import '../features/vault/application/vault_providers.dart';
import '../features/vault/domain/vault_store.dart';

/// Security services can be swapped because tests have no platform keystore, biometrics or window.
List<Override> dependencies(
  VaultStore vaultStore, {
  PinStore? pins,
  SecuritySettingsRepository? securitySettings,
  BiometricAuth? biometrics,
  WindowPrivacy? windowPrivacy,
}) => [
  vaultStoreProvider.overrideWithValue(vaultStore),
  hostRepositoryProvider.overrideWith((ref) => VaultHostRepository(ref.watch(vaultStoreProvider))),
  groupRepositoryProvider.overrideWith((ref) => VaultGroupRepository(ref.watch(vaultStoreProvider))),
  knownHostRepositoryProvider.overrideWith((ref) => VaultKnownHostRepository(ref.watch(vaultStoreProvider))),
  sshConnectorProvider.overrideWithValue(const DartSsh2Connector()),
  sshKeyRepositoryProvider.overrideWith((ref) => VaultSshKeyRepository(ref.watch(vaultStoreProvider))),
  identityRepositoryProvider.overrideWith((ref) => VaultIdentityRepository(ref.watch(vaultStoreProvider))),
  sshKeyToolProvider.overrideWithValue(const DartSsh2KeyTool()),
  pinStoreProvider.overrideWithValue(pins ?? SecureStoragePinStore()),
  securitySettingsRepositoryProvider.overrideWithValue(securitySettings ?? const SecureStorageSettingsRepository()),
  biometricAuthProvider.overrideWithValue(biometrics ?? LocalAuthBiometrics()),
  windowPrivacyProvider.overrideWithValue(windowPrivacy ?? const MethodChannelWindowPrivacy()),
];
