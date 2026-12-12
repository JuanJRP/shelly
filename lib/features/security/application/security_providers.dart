import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/security_settings.dart';
import '../domain/repositories/security_settings_repository.dart';
import '../domain/services/security_services.dart';
import 'use_cases/pin_use_cases.dart';
import 'use_cases/verify_pin.dart';

// Implementations are bound in app/dependencies.dart.
final pinStoreProvider = Provider<PinStore>((_) => throw UnimplementedError('pinStoreProvider must be overridden'));
final biometricAuthProvider = Provider<BiometricAuth>(
  (_) => throw UnimplementedError('biometricAuthProvider must be overridden'),
);
final windowPrivacyProvider = Provider<WindowPrivacy>(
  (_) => throw UnimplementedError('windowPrivacyProvider must be overridden'),
);
final securitySettingsRepositoryProvider = Provider<SecuritySettingsRepository>(
  (_) => throw UnimplementedError('securitySettingsRepositoryProvider must be overridden'),
);
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

final verifyPinProvider = Provider((ref) => VerifyPin(ref.watch(pinStoreProvider), clock: ref.watch(clockProvider)));
final createPinProvider = Provider((ref) => CreatePin(ref.watch(pinStoreProvider)));

final securitySettingsProvider = AsyncNotifierProvider<SecuritySettingsController, SecuritySettings>(
  SecuritySettingsController.new,
);

class SecuritySettingsController extends AsyncNotifier<SecuritySettings> {
  @override
  Future<SecuritySettings> build() async {
    final settings = await ref.watch(securitySettingsRepositoryProvider).load();
    await ref.read(windowPrivacyProvider).setHiddenInRecents(settings.hideInRecents);
    return settings;
  }

  Future<void> change(SecuritySettings settings) async {
    await ref.read(securitySettingsRepositoryProvider).save(settings);
    await ref.read(windowPrivacyProvider).setHiddenInRecents(settings.hideInRecents);
    state = AsyncData(settings);
  }
}

enum LockStatus { loading, needsSetup, locked, unlocked }

final appLockProvider = NotifierProvider<AppLock, LockStatus>(AppLock.new);

/// Locks on start, after [SecuritySettings.autoLock] in the background, and after the same time without touches
/// in the foreground. "Al salir" locks on every return from the background and never while in use.
class AppLock extends Notifier<LockStatus> {
  DateTime? _backgroundedAt;
  Timer? _idleTimer;
  bool _exitAllowed = false;

  @override
  LockStatus build() {
    ref.onDispose(() => _idleTimer?.cancel());
    unawaited(_start());
    return LockStatus.loading;
  }

  Future<void> _start() async {
    final hasPin = await ref.read(pinStoreProvider).hasPin();
    await ref.read(securitySettingsProvider.future);
    if (ref.mounted) state = hasPin ? LockStatus.locked : LockStatus.needsSetup;
  }

  void unlock() {
    state = LockStatus.unlocked;
    userActivity();
  }

  void lock() {
    _idleTimer?.cancel();
    if (state == LockStatus.unlocked) state = LockStatus.locked;
  }

  void userActivity() {
    _idleTimer?.cancel();
    final after = _autoLock.after;
    if (state == LockStatus.unlocked && after > Duration.zero) _idleTimer = Timer(after, lock);
  }

  /// For a system screen the app opens itself, such as the folder picker: coming back from it does not lock.
  void allowNextExit() => _exitAllowed = true;

  void backgrounded() {
    _idleTimer?.cancel();
    _backgroundedAt = ref.read(clockProvider)();
  }

  void foregrounded() {
    final since = _backgroundedAt;
    final exitAllowed = _exitAllowed;
    _backgroundedAt = null;
    _exitAllowed = false;
    if (since == null || state != LockStatus.unlocked) return;
    if (exitAllowed) return userActivity();
    if (ref.read(clockProvider)().difference(since) >= _autoLock.after) {
      lock();
    } else {
      userActivity();
    }
  }

  AutoLock get _autoLock => ref.read(securitySettingsProvider).value?.autoLock ?? AutoLock.immediately;
}
