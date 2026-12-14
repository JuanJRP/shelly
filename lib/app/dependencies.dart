import 'dart:io';

import 'package:flutter_riverpod/misc.dart';

import '../features/files/infrastructure/directory_local_files.dart';
import '../features/hosts/infrastructure/file_selector_text_file_picker.dart';
import '../features/security/infrastructure/desktop_security.dart';
import '../features/sync/infrastructure/directory_folder_access.dart';
import '../features/terminal/infrastructure/desktop_session_keeper.dart';
import '../features/terminal/infrastructure/serial/tty_serial_ports.dart';
import '../features/terminal/infrastructure/serial/usb_serial_ports.dart';
import '../features/connection/application/connection_providers.dart';
import '../features/connection/domain/services/ssh_connector.dart';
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
import '../features/settings/application/language_providers.dart';
import '../features/settings/domain/app_language.dart';
import '../features/settings/infrastructure/secure_storage_language_store.dart';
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
import '../features/terminal/domain/local_shell.dart';
import '../features/terminal/infrastructure/secure_storage_command_history.dart';
import '../features/terminal/infrastructure/secure_storage_terminal_settings.dart';
import '../features/terminal/domain/session_keeper.dart';
import '../features/terminal/infrastructure/foreground_session_keeper.dart';
import '../features/updates/application/updates_providers.dart';
import '../features/updates/domain/updates.dart';
import '../features/updates/infrastructure/apk_update_installer.dart';
import '../features/updates/infrastructure/github_release_source.dart';
import '../features/updates/infrastructure/release_page_installer.dart';
import '../features/updates/infrastructure/secure_storage_update_settings.dart';
import '../features/vault/application/vault_providers.dart';
import '../features/vault/domain/vault_store.dart';

/// Android services go through the app's own platform channels; desktop builds use plain folders and file
/// dialogs instead.
final _desktop = Platform.isLinux || Platform.isMacOS || Platform.isWindows;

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
  ReleaseSource? releases,
  UpdateSettingsStore? updateSettings,
  LocalShell? localShell,
  SshConnector? sshConnector,
  LanguageStore? languageStore,
  AppLanguage language = AppLanguage.system,
}) => [
  vaultStoreProvider.overrideWithValue(vaultStore),
  cloudInventoryProvider.overrideWithValue(const HttpCloudInventory()),
  lanScannerProvider.overrideWithValue(const SocketLanScanner()),
  hostRepositoryProvider.overrideWith((ref) => VaultHostRepository(ref.watch(vaultStoreProvider))),
  groupRepositoryProvider.overrideWith((ref) => VaultGroupRepository(ref.watch(vaultStoreProvider))),
  knownHostRepositoryProvider.overrideWith((ref) => VaultKnownHostRepository(ref.watch(vaultStoreProvider))),
  portForwardRepositoryProvider.overrideWith((ref) => VaultPortForwardRepository(ref.watch(vaultStoreProvider))),
  sshConnectorProvider.overrideWithValue(sshConnector ?? const DartSsh2Connector()),
  sshKeyRepositoryProvider.overrideWith((ref) => VaultSshKeyRepository(ref.watch(vaultStoreProvider))),
  identityRepositoryProvider.overrideWith((ref) => VaultIdentityRepository(ref.watch(vaultStoreProvider))),
  sshKeyToolProvider.overrideWithValue(const DartSsh2KeyTool()),
  pinStoreProvider.overrideWithValue(pins ?? SecureStoragePinStore()),
  securitySettingsRepositoryProvider.overrideWithValue(securitySettings ?? const SecureStorageSettingsRepository()),
  biometricAuthProvider.overrideWithValue(biometrics ?? (_desktop ? const DesktopBiometrics() : LocalAuthBiometrics())),
  windowPrivacyProvider.overrideWithValue(
    windowPrivacy ?? (_desktop ? const DesktopWindowPrivacy() : const MethodChannelWindowPrivacy()),
  ),
  syncFolderAccessProvider.overrideWithValue(
    folders ?? (_desktop ? const DirectoryFolderAccess() : const SafFolderAccess()),
  ),
  snippetRepositoryProvider.overrideWithValue(VaultSnippetRepository(vaultStore)),
  textFilePickerProvider.overrideWithValue(
    _desktop ? const FileSelectorTextFilePicker() : const DocumentTextFilePicker(),
  ),
  gitTransportProvider.overrideWithValue(const GitSshTransport()),
  terminalSettingsStoreProvider.overrideWithValue(terminalSettings ?? const SecureStorageTerminalSettings()),
  localShellProvider.overrideWithValue(localShell ?? const PtyLocalShell()),
  serialPortsProvider.overrideWithValue(_desktop ? const TtySerialPorts() : const UsbSerialPorts()),
  commandHistoryStoreProvider.overrideWithValue(commandHistory ?? const SecureStorageCommandHistory()),
  sessionLogStoreProvider.overrideWithValue(EncryptedSessionLogs()),
  sessionKeeperProvider.overrideWithValue(
    sessionKeeper ?? (_desktop ? const DesktopSessionKeeper() : const ForegroundSessionKeeper()),
  ),
  localFilesProvider.overrideWithValue(localFiles ?? (_desktop ? const DirectoryLocalFiles() : const SafLocalFiles())),
  syncCryptoProvider.overrideWithValue(const Argon2SyncCrypto()),
  syncStateStoreProvider.overrideWithValue(syncState ?? const SecureStorageSyncState()),
  releaseSourceProvider.overrideWithValue(releases ?? const GitHubReleaseSource()),
  updateInstallerProvider.overrideWithValue(
    Platform.isAndroid ? const ApkUpdateInstaller() : const ReleasePageInstaller(),
  ),
  updateSettingsStoreProvider.overrideWithValue(updateSettings ?? const SecureStorageUpdateSettings()),
  languageStoreProvider.overrideWithValue(languageStore ?? const SecureStorageLanguageStore()),
  savedLanguageProvider.overrideWithValue(language),
];
