import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/dependencies.dart';
import 'features/settings/domain/app_language.dart';
import 'features/settings/infrastructure/secure_storage_language_store.dart';
import 'features/vault/infrastructure/encrypted_vault_store.dart';
import 'features/vault/infrastructure/vault_key_source.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();

  final supportDir = await getApplicationSupportDirectory();
  final vaultStore = EncryptedVaultStore(
    file: File('${supportDir.path}/vault.bin'),
    keySource: const SecureStorageVaultKeySource(),
  );

  const languageStore = SecureStorageLanguageStore();
  final language = await languageStore.load() ?? AppLanguage.system;

  runApp(
    ProviderScope(
      overrides: dependencies(vaultStore, languageStore: languageStore, language: language),
      child: const ShellyApp(),
    ),
  );
}

void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (font, file) in [('Inter', 'Inter-OFL.txt'), ('JetBrains Mono', 'JetBrainsMono-OFL.txt')]) {
      yield LicenseEntryWithLineBreaks([font], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
}
