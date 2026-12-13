import 'package:flutter_riverpod/misc.dart';

import '../features/connection/application/connection_providers.dart';
import '../features/connection/infrastructure/dartssh2_connector.dart';
import '../features/connection/infrastructure/vault_known_host_repository.dart';
import '../features/connection/infrastructure/vault_port_forward_repository.dart';
import '../features/files/application/files_providers.dart';
import '../features/files/domain/local_files.dart';
import '../features/files/infrastructure/saf_local_files.dart';
import '../features/hosts/application/hosts_providers.dart';
import '../features/hosts/infrastructure/http_cloud_inventory.dart';
import '../features/hosts/infrastructure/socket_lan_scanner.dart';
import '../features/hosts/infrastructure/vault_group_repository.dart';
import '../features/hosts/infrastructure/vault_host_repository.dart';
import '../features/hosts/infrastructure/document_text_file_picker.dart';
import '../features/keys/application/keys_providers.dart';
import '../features/keys/infrastructure/dartssh2_key_tool.dart';
import '../features/keys/infrastructure/vault_key_repositories.dart';
import '../features/security/application/security_providers.dart';
import '../features/security/domain/repositories/security_settings_repository.dart';
import '../features/security/domain/services/security_services.dart';
import '../features/security/infrastructure/secure_storage_security.dart';
import '../features/snippets/application/snippets_providers.dart';
import '../features/snippets/infrastructure/vault_snippet_repository.dart';
import '../features/sync/application/sync_providers.dart';
import '../features/sync/domain/sync.dart';
import '../features/sync/infrastructure/git/git_ssh_transport.dart';
import '../features/sync/infrastructure/sync_infrastructure.dart';
import '../features/terminal/application/open_sessions.dart';
import '../features/terminal/application/terminal_settings_providers.dart';
import '../features/terminal/domain/terminal_settings.dart';
import '../features/terminal/domain/command_history.dart';
import '../features/terminal/infrastructure/encrypted_session_logs.dart';
import '../features/terminal/infrastructure/pty_local_shell.dart';
import '../features/terminal/infrastructure/secure_storage_command_history.dart';
import '../features/terminal/infrastructure/secure_storage_terminal_settings.dart';
import '../features/terminal/domain/session_keeper.dart';
import '../features/terminal/infrastructure/foreground_session_keeper.dart';
import '../features/vault/application/vault_providers.dart';
import '../features/vault/domain/vault_store.dart';

/// Platform services can be swapped because tests have no keystore, biometrics, window or document picker.
List<Override> dependencies(
  VaultStore vaultStore, {
  PinStore? pins,
  SecuritySettingsRepository? securitySettings,
  BiometricAuth? biometrics,
  WindowPrivacy? windowPrivacy,
  SyncFolderAccess? folders,
  SyncStateStore? syncState,
  SessionKeeper? sessionKeeper,
  TerminalSettingsStore? terminalSettings,
  LocalFiles? localFiles,
  CommandHistoryStore? commandHistory,
}) => [
  vaultStoreProvider.overrideWithValue(vaultStore),
  cloudInventoryProvider.overrideWithValue(const HttpCloudInventory()),
  lanScannerProvider.overrideWithValue(const SocketLanScanner()),
  hostRepositoryProvider.overrideWith((ref) => VaultHostRepository(ref.watch(vaultStoreProvider))),
  groupRepositoryProvider.overrideWith((ref) => VaultGroupRepository(ref.watch(vaultStoreProvider))),
  knownHostRepositoryProvider.overrideWith((ref) => VaultKnownHostRepository(ref.watch(vaultStoreProvider))),
  portForwardRepositoryProvider.overrideWith((ref) => VaultPortForwardRepository(ref.watch(vaultStoreProvider))),
  sshConnectorProvider.overrideWithValue(const DartSsh2Connector()),
  sshKeyRepositoryProvider.overrideWith((ref) => VaultSshKeyRepository(ref.watch(vaultStoreProvider))),
  identityRepositoryProvider.overrideWith((ref) => VaultIdentityRepository(ref.watch(vaultStoreProvider))),
  sshKeyToolProvider.overrideWithValue(const DartSsh2KeyTool()),
  pinStoreProvider.overrideWithValue(pins ?? SecureStoragePinStore()),
  securitySettingsRepositoryProvider.overrideWithValue(securitySettings ?? const SecureStorageSettingsRepository()),
  biometricAuthProvider.overrideWithValue(biometrics ?? LocalAuthBiometrics()),
  windowPrivacyProvider.overrideWithValue(windowPrivacy ?? const MethodChannelWindowPrivacy()),
  syncFolderAccessProvider.overrideWithValue(folders ?? const SafFolderAccess()),
  snippetRepositoryProvider.overrideWithValue(VaultSnippetRepository(vaultStore)),
  textFilePickerProvider.overrideWithValue(const DocumentTextFilePicker()),
  gitTransportProvider.overrideWithValue(const GitSshTransport()),
  terminalSettingsStoreProvider.overrideWithValue(terminalSettings ?? const SecureStorageTerminalSettings()),
  localShellProvider.overrideWithValue(const PtyLocalShell()),
  commandHistoryStoreProvider.overrideWithValue(commandHistory ?? const SecureStorageCommandHistory()),
  sessionLogStoreProvider.overrideWithValue(EncryptedSessionLogs()),
  sessionKeeperProvider.overrideWithValue(sessionKeeper ?? const ForegroundSessionKeeper()),
  localFilesProvider.overrideWithValue(localFiles ?? const SafLocalFiles()),
  syncCryptoProvider.overrideWithValue(const Argon2SyncCrypto()),
  syncStateStoreProvider.overrideWithValue(syncState ?? const SecureStorageSyncState()),
];
