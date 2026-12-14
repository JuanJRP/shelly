import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/app_language.dart';

// Bound in app/dependencies.dart.
final languageStoreProvider = Provider<LanguageStore>(
  (_) => throw UnimplementedError('languageStoreProvider must be overridden'),
);

/// Read in main before the first frame, so the app does not start in one language and switch.
final savedLanguageProvider = Provider<AppLanguage>((_) => AppLanguage.system);

final appLanguageProvider = NotifierProvider<AppLanguageController, AppLanguage>(AppLanguageController.new);

class AppLanguageController extends Notifier<AppLanguage> {
  @override
  AppLanguage build() => ref.read(savedLanguageProvider);

  void change(AppLanguage language) {
    state = language;
    unawaited(ref.read(languageStoreProvider).save(language));
  }
}
