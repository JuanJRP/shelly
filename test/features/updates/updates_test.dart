import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/security/application/security_providers.dart';
import 'package:shelly/features/updates/application/updates_providers.dart';
import 'package:shelly/features/updates/domain/updates.dart';

import '../../support/test_dependencies.dart';

class _Releases implements ReleaseSource {
  _Releases(this.version);

  final String? version;
  int calls = 0;

  @override
  Future<AppRelease?> latest() async {
    calls++;
    return version == null ? null : (version: version!, download: Uri.parse('https://example.test/shelly.apk'));
  }
}

void main() {
  final now = DateTime(2026, 12, 12, 10);

  ProviderContainer container(_Releases releases, MemoryUpdateSettings store) => ProviderContainer(
    overrides: [
      releaseSourceProvider.overrideWithValue(releases),
      updateSettingsStoreProvider.overrideWithValue(store),
      appVersionProvider.overrideWith((_) async => '0.1.0'),
      clockProvider.overrideWithValue(() => now),
    ],
  );

  test('versions compare by major, minor and patch', () {
    expect(isNewerVersion('v0.2.0', '0.1.0'), isTrue);
    expect(isNewerVersion('v0.1.10', '0.1.9'), isTrue);
    expect(isNewerVersion('v1.0.0', '0.9.9'), isTrue);
    expect(isNewerVersion('v0.1.0', '0.1.0+3'), isFalse);
    expect(isNewerVersion('v0.0.9', '0.1.0'), isFalse);
  });

  test('a newer release is offered and the check is remembered', () async {
    final store = MemoryUpdateSettings();
    final c = container(_Releases('v0.2.0'), store);
    expect((await c.read(updatesProvider.notifier).checkIfDue())?.version, 'v0.2.0');
    expect(store.saved.lastCheck, now);
  });

  test('the same or an older release is not offered', () async {
    final c = container(_Releases('v0.1.0'), MemoryUpdateSettings());
    expect(await c.read(updatesProvider.notifier).check(), isNull);
  });

  test('on start it checks at most once a day, and never when turned off', () async {
    final releases = _Releases('v0.2.0');
    final recent = MemoryUpdateSettings()
      ..saved = (checkOnStart: true, lastCheck: now.subtract(const Duration(hours: 3)));
    expect(await container(releases, recent).read(updatesProvider.notifier).checkIfDue(), isNull);

    final off = MemoryUpdateSettings()..saved = (checkOnStart: false, lastCheck: null);
    expect(await container(releases, off).read(updatesProvider.notifier).checkIfDue(), isNull);
    expect(releases.calls, 0);

    final stale = MemoryUpdateSettings()
      ..saved = (checkOnStart: true, lastCheck: now.subtract(const Duration(days: 2)));
    expect(await container(releases, stale).read(updatesProvider.notifier).checkIfDue(), isNotNull);
  });
}
