import '../../../core/i18n.dart';

enum AppLanguage { system, spanish, english }

/// The device's language when it is Spanish or English; English for any other.
Language resolveLanguage(AppLanguage chosen, String deviceLanguageCode) => switch (chosen) {
  AppLanguage.spanish => Language.spanish,
  AppLanguage.english => Language.english,
  AppLanguage.system => deviceLanguageCode == 'es' ? Language.spanish : Language.english,
};

abstract interface class LanguageStore {
  Future<AppLanguage?> load();

  Future<void> save(AppLanguage language);
}
