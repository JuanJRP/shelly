import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../security/application/security_providers.dart';
import '../domain/updates.dart';

// Bound in app/dependencies.dart.
final releaseSourceProvider = Provider<ReleaseSource>(
  (_) => throw UnimplementedError('releaseSourceProvider must be overridden'),
);
final updateInstallerProvider = Provider<UpdateInstaller>(
  (_) => throw UnimplementedError('updateInstallerProvider must be overridden'),
);
final updateSettingsStoreProvider = Provider<UpdateSettingsStore>(
  (_) => throw UnimplementedError('updateSettingsStoreProvider must be overridden'),
);

final appVersionProvider = FutureProvider<String>((_) async => (await PackageInfo.fromPlatform()).version);

final updatesProvider = AsyncNotifierProvider<Updates, UpdateSettings>(Updates.new);

class Updates extends AsyncNotifier<UpdateSettings> {
  static const _interval = Duration(days: 1);

  @override
  Future<UpdateSettings> build() => ref.read(updateSettingsStoreProvider).load();

  Future<void> setCheckOnStart(bool on) async => _save((checkOnStart: on, lastCheck: (await future).lastCheck));

  /// The release newer than this build, or null when up to date. Network errors are thrown.
  Future<AppRelease?> check() async {
    final release = await ref.read(releaseSourceProvider).latest();
    await _save((checkOnStart: (await future).checkOnStart, lastCheck: ref.read(clockProvider)()));
    final current = await ref.read(appVersionProvider.future);
    return release != null && isNewerVersion(release.version, current) ? release : null;
  }

  /// At most once a day, and quietly: a failed check on start is not worth an error.
  Future<AppRelease?> checkIfDue() async {
    final settings = await future;
    final last = settings.lastCheck;
    if (!settings.checkOnStart || (last != null && ref.read(clockProvider)().difference(last) < _interval)) return null;
    try {
      return await check();
    } on Object {
      return null;
    }
  }

  Future<void> _save(UpdateSettings settings) async {
    await ref.read(updateSettingsStoreProvider).save(settings);
    state = AsyncData(settings);
  }
}
