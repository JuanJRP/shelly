import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/vault_store.dart';

// Provided in main(): the store needs the app support directory, which is only known at runtime.
final vaultStoreProvider = Provider<VaultStore>(
  (_) => throw UnimplementedError('vaultStoreProvider must be overridden'),
);

/// Bumped when records change outside the app's own screens (a sync), so lists reload.
final vaultRevisionProvider = NotifierProvider<VaultRevision, int>(VaultRevision.new);

class VaultRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}
