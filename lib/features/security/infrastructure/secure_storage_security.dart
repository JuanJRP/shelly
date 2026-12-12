import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../domain/entities/security_settings.dart';
import '../domain/repositories/security_settings_repository.dart';
import '../domain/services/security_services.dart';

class SecureStoragePinStore implements PinStore {
  SecureStoragePinStore([this._storage = const FlutterSecureStorage()]);

  static const _hashKey = 'pin_hash';
  static const _saltKey = 'pin_salt';
  static const _failuresKey = 'pin_failures';

  final FlutterSecureStorage _storage;
  final _kdf = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 60000, bits: 256);

  Future<List<int>> _hash(String pin, List<int> salt) async =>
      (await _kdf.deriveKeyFromPassword(password: pin, nonce: salt)).extractBytes();

  @override
  Future<bool> hasPin() async => await _storage.read(key: _hashKey) != null;

  @override
  Future<void> setPin(String pin) async {
    final salt = SecretKeyData.random(length: 16).bytes;
    await _storage.write(key: _saltKey, value: base64Encode(salt));
    await _storage.write(key: _hashKey, value: base64Encode(await _hash(pin, salt)));
  }

  @override
  Future<bool> verify(String pin) async {
    final hash = await _storage.read(key: _hashKey);
    final salt = await _storage.read(key: _saltKey);
    if (hash == null || salt == null) return false;
    final expected = base64Decode(hash);
    final actual = await _hash(pin, base64Decode(salt));
    var difference = expected.length ^ actual.length;
    for (var i = 0; i < expected.length && i < actual.length; i++) {
      difference |= expected[i] ^ actual[i];
    }
    return difference == 0;
  }

  @override
  Future<int> failedAttempts() async => int.tryParse(await _storage.read(key: _failuresKey) ?? '') ?? 0;

  @override
  Future<void> setFailedAttempts(int count) => _storage.write(key: _failuresKey, value: '$count');
}

class SecureStorageSettingsRepository implements SecuritySettingsRepository {
  const SecureStorageSettingsRepository([this._storage = const FlutterSecureStorage()]);

  static const _key = 'security_settings';

  final FlutterSecureStorage _storage;

  @override
  Future<SecuritySettings> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return const SecuritySettings();
    final data = jsonDecode(raw) as Map<String, Object?>;
    return SecuritySettings(
      biometricUnlock: data['biometricUnlock'] as bool? ?? false,
      autoLock: AutoLock.values.asNameMap()[data['autoLock']] ?? AutoLock.fiveMinutes,
      hideInRecents: data['hideInRecents'] as bool? ?? true,
    );
  }

  @override
  Future<void> save(SecuritySettings settings) => _storage.write(
    key: _key,
    value: jsonEncode({
      'biometricUnlock': settings.biometricUnlock,
      'autoLock': settings.autoLock.name,
      'hideInRecents': settings.hideInRecents,
    }),
  );
}

class LocalAuthBiometrics implements BiometricAuth {
  LocalAuthBiometrics();

  final _auth = LocalAuthentication();

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported() && (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason, biometricOnly: true);
    } on Exception {
      return false;
    }
  }
}

class MethodChannelWindowPrivacy implements WindowPrivacy {
  const MethodChannelWindowPrivacy();

  static const _channel = MethodChannel('shelly/window');

  @override
  Future<void> setHiddenInRecents(bool hidden) => _channel.invokeMethod<void>('setHiddenInRecents', hidden);
}
