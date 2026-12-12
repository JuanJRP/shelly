import '../entities/security_settings.dart';

abstract interface class SecuritySettingsRepository {
  Future<SecuritySettings> load();

  Future<void> save(SecuritySettings settings);
}
