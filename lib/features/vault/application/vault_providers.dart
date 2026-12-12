import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/vault_store.dart';

// Provided in main(): the store needs the app support directory, which is only known at runtime.
final vaultStoreProvider = Provider<VaultStore>(
  (_) => throw UnimplementedError('vaultStoreProvider must be overridden'),
);
