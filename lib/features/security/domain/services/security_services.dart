abstract interface class PinStore {
  Future<bool> hasPin();

  Future<void> setPin(String pin);

  Future<bool> verify(String pin);

  Future<int> failedAttempts();

  Future<void> setFailedAttempts(int count);
}

abstract interface class BiometricAuth {
  Future<bool> isAvailable();

  Future<bool> authenticate(String reason);
}

abstract interface class WindowPrivacy {
  Future<void> setHiddenInRecents(bool hidden);
}
