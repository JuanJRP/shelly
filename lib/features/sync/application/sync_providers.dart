import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../connection/application/connection_providers.dart';
import '../../keys/application/keys_providers.dart';
import '../../security/application/security_providers.dart';
import '../../vault/application/vault_providers.dart';
import '../domain/sync.dart';
import 'open_backend.dart';
import 'sync_service.dart';
import '../../../core/i18n.dart';

// Implementations are bound in app/dependencies.dart.
final syncFolderAccessProvider = Provider<SyncFolderAccess>(
  (_) => throw UnimplementedError('syncFolderAccessProvider must be overridden'),
);
final gitTransportProvider = Provider<GitTransport>(
  (_) => throw UnimplementedError('gitTransportProvider must be overridden'),
);
final syncCryptoProvider = Provider<SyncCrypto>(
  (_) => throw UnimplementedError('syncCryptoProvider must be overridden'),
);
final syncStateStoreProvider = Provider<SyncStateStore>(
  (_) => throw UnimplementedError('syncStateStoreProvider must be overridden'),
);

final syncServiceProvider = Provider(
  (ref) => SyncService(
    vault: ref.watch(vaultStoreProvider),
    openBackend: backendOpener(
      folders: ref.watch(syncFolderAccessProvider),
      git: ref.watch(gitTransportProvider),
      keys: ref.watch(sshKeyRepositoryProvider),
      knownHosts: ref.watch(knownHostRepositoryProvider),
    ),
    crypto: ref.watch(syncCryptoProvider),
    state: ref.watch(syncStateStoreProvider),
    clock: ref.watch(clockProvider),
  ),
);

typedef SyncStatus = ({SyncSettings? settings, bool syncing, Failure? error});

final syncControllerProvider = AsyncNotifierProvider<SyncController, SyncStatus>(SyncController.new);

/// Syncs when the app is unlocked and when it goes to the background, besides on demand.
class SyncController extends AsyncNotifier<SyncStatus> {
  @override
  Future<SyncStatus> build() async {
    ref.listen(appLockProvider, (previous, next) {
      if (next == LockStatus.unlocked && previous != LockStatus.unlocked) unawaited(sync());
    });
    final lifecycle = AppLifecycleListener(onHide: () => unawaited(sync()));
    ref.onDispose(lifecycle.dispose);
    return (settings: await ref.read(syncStateStoreProvider).loadSettings(), syncing: false, error: null);
  }

  SyncService get _service => ref.read(syncServiceProvider);

  Future<void> sync() async {
    final current = state.value;
    if (current == null || current.settings == null || current.syncing) return;
    await _run(_service.syncNow);
  }

  Future<Failure?> enable(SyncTarget target, String password) => _run(() => _service.enable(target, password));

  Future<Failure?> unlockWithNewPassword(String password) => _run(() => _service.unlockWithNewPassword(password));

  Future<Failure?> changePassword(String password, String confirmation) async {
    final result = await _service.changePassword(password, confirmation);
    if (result case Err(:final failure)) return failure;
    await sync();
    return null;
  }

  Future<Result<List<SyncVersion>>> history() => _service.history();

  Future<Failure?> restore(SyncVersion version) => _run(() => _service.restore(version));

  Future<void> disable() async {
    await _service.disable();
    state = const AsyncData((settings: null, syncing: false, error: null));
  }

  Future<Failure?> _run(Future<Result<SyncSettings>> Function() action) async {
    final before = state.value ?? (settings: null, syncing: false, error: null);
    state = AsyncData((settings: before.settings, syncing: true, error: before.error));
    final result = await action();
    if (!ref.mounted) return null;
    switch (result) {
      case Ok(:final value):
        state = AsyncData((settings: value, syncing: false, error: null));
        ref.read(vaultRevisionProvider.notifier).bump();
        return null;
      case Err(:final failure):
        final settings = await ref.read(syncStateStoreProvider).loadSettings();
        state = AsyncData((settings: settings, syncing: false, error: failure));
        return failure;
    }
  }
}

String describeLastSync(SyncSettings? settings, DateTime now) {
  if (settings == null) return tr('Desactivada');
  final last = settings.lastSync;
  if (last == null) return tr('{0} · sin sincronizar', [settings.target.label]);
  final ago = now.difference(last);
  final when = ago.inMinutes < 1
      ? tr('ahora')
      : ago.inHours < 1
      ? tr('hace {0} min', [ago.inMinutes])
      : ago.inDays < 1
      ? tr('hace {0} h', [ago.inHours])
      : tr('hace {0} d', [ago.inDays]);
  return '${settings.target.label} · $when';
}
