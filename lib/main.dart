import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'features/vault/application/vault_providers.dart';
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

  runApp(
    ProviderScope(
      overrides: [vaultStoreProvider.overrideWithValue(vaultStore)],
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
