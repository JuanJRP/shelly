import '../domain/services/security_services.dart';

/// Desktop windows have no recents screen to hide from.
class DesktopWindowPrivacy implements WindowPrivacy {
  const DesktopWindowPrivacy();

  @override
  Future<void> setHiddenInRecents(bool hidden) async {}
}

/// local_auth has no Linux support; the PIN is the only lock there.
class DesktopBiometrics implements BiometricAuth {
  const DesktopBiometrics();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<bool> authenticate(String reason) async => false;
}
