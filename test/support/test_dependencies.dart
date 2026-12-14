import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/app/dependencies.dart';
import 'package:shelly/features/security/application/security_providers.dart';
import 'package:shelly/features/security/domain/entities/security_settings.dart';
import 'package:shelly/features/security/domain/repositories/security_settings_repository.dart';
import 'package:shelly/features/security/domain/services/security_services.dart';
import 'package:shelly/features/sync/domain/sync.dart';
import 'package:shelly/features/connection/domain/services/ssh_connector.dart';
import 'package:shelly/features/terminal/domain/command_history.dart';
import 'package:shelly/features/terminal/domain/local_shell.dart';
import 'package:shelly/features/terminal/domain/session_keeper.dart';
import 'package:shelly/features/terminal/domain/terminal_settings.dart';
import 'package:shelly/features/vault/domain/vault_store.dart';
import 'package:shelly/features/settings/domain/app_language.dart';
import 'package:shelly/features/updates/domain/updates.dart';

import 'memory_vault_store.dart';

class MemoryPinStore implements PinStore {
  MemoryPinStore([this.pin]);

  String? pin;
  int failures = 0;

  @override
  Future<bool> hasPin() async => pin != null;

  @override
  Future<void> setPin(String pin) async => this.pin = pin;

  @override
  Future<bool> verify(String pin) async => pin == this.pin;

  @override
  Future<int> failedAttempts() async => failures;

  @override
  Future<void> setFailedAttempts(int count) async => failures = count;
}

class MemorySettingsRepository implements SecuritySettingsRepository {
  // "Al salir" keeps widget tests free of pending idle timers.
  SecuritySettings settings = const SecuritySettings(autoLock: AutoLock.immediately);

  @override
  Future<SecuritySettings> load() async => settings;

  @override
  Future<void> save(SecuritySettings settings) async => this.settings = settings;
}

class FakeBiometrics implements BiometricAuth {
  bool available = false;
  bool succeeds = true;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async => succeeds;
}

class NoWindowPrivacy implements WindowPrivacy {
  @override
  Future<void> setHiddenInRecents(bool hidden) async {}
}

class MemoryFolder implements SyncFolderAccess {
  final files = <String, Uint8List>{};

  @override
  Future<FolderTarget?> pick() async => const FolderTarget(uri: 'memory', name: 'Sync');

  @override
  Future<Result<Uint8List?>> read(FolderTarget folder, String name) async => Ok(files[name]);

  @override
  Future<Result<void>> write(FolderTarget folder, String name, Uint8List bytes) async {
    files[name] = bytes;
    return const Ok(null);
  }
}

class MemorySyncState implements SyncStateStore {
  SyncSettings? settings;
  SyncKey? key;

  @override
  Future<SyncSettings?> loadSettings() async => settings;

  @override
  Future<void> saveSettings(SyncSettings settings) async => this.settings = settings;

  @override
  Future<SyncKey?> loadKey() async => key;

  @override
  Future<void> saveKey(SyncKey key) async => this.key = key;

  @override
  Future<void> clear() async => settings = key = null;
}

class MemoryLanguageStore implements LanguageStore {
  AppLanguage? saved;

  @override
  Future<AppLanguage?> load() async => saved;

  @override
  Future<void> save(AppLanguage language) async => saved = language;
}

class MemoryTerminalSettings implements TerminalSettingsStore {
  TerminalSettings? saved;

  @override
  Future<TerminalSettings?> load() async => saved;

  @override
  Future<void> save(TerminalSettings settings) async => saved = settings;
}

class MemoryCommandHistory implements CommandHistoryStore {
  final saved = <String, List<String>>{};

  @override
  Future<List<String>> load(String hostId) async => saved[hostId] ?? const [];

  @override
  Future<void> save(String hostId, List<String> history) async => saved[hostId] = history;
}

class NoSessionKeeper implements SessionKeeper {
  @override
  Future<void> update(List<String> titles) async {}

  @override
  Future<void> alert(String title, String body) async {}

  @override
  void onDisconnectAll(void Function() handler) {}
}

class NoReleases implements ReleaseSource {
  @override
  Future<AppRelease?> latest() async => null;
}

class MemoryUpdateSettings implements UpdateSettingsStore {
  UpdateSettings saved = (checkOnStart: true, lastCheck: null);

  @override
  Future<UpdateSettings> load() async => saved;

  @override
  Future<void> save(UpdateSettings settings) async => saved = settings;
}

class _Unlocked extends AppLock {
  @override
  LockStatus build() => LockStatus.unlocked;
}

/// The app's real bindings with in-memory security. [locked] keeps the real lock flow; otherwise the app
/// starts unlocked so feature tests can go straight to their screens.
List<Override> testDependencies({
  VaultStore? vault,
  PinStore? pins,
  BiometricAuth? biometrics,
  SecuritySettingsRepository? settings,
  bool locked = false,
  LocalShell? localShell,
  SshConnector? sshConnector,
  CommandHistoryStore? commandHistory,
  LanguageStore? languageStore,
}) => [
  ...dependencies(
    vault ?? MemoryVaultStore(),
    pins: pins ?? MemoryPinStore('123456'),
    securitySettings: settings ?? MemorySettingsRepository(),
    biometrics: biometrics ?? FakeBiometrics(),
    windowPrivacy: NoWindowPrivacy(),
    folders: MemoryFolder(),
    syncState: MemorySyncState(),
    sessionKeeper: NoSessionKeeper(),
    terminalSettings: MemoryTerminalSettings(),
    commandHistory: commandHistory ?? MemoryCommandHistory(),
    releases: NoReleases(),
    updateSettings: MemoryUpdateSettings(),
    localShell: localShell,
    sshConnector: sshConnector,
    languageStore: languageStore ?? MemoryLanguageStore(),
    language: AppLanguage.spanish,
  ),
  if (!locked) appLockProvider.overrideWith(_Unlocked.new),
];
