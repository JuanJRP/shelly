import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/app/app.dart';
import 'package:shelly/features/security/application/security_providers.dart';
import 'package:shelly/features/security/application/use_cases/verify_pin.dart';
import 'package:shelly/features/security/domain/entities/security_settings.dart';
import 'package:shelly/features/security/infrastructure/secure_storage_security.dart';

import '../../support/test_dependencies.dart';

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> typePin(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    await tester.tap(find.text(digit));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  group('VerifyPin', () {
    test('waits after five wrong PINs and doubles the wait', () async {
      var now = DateTime(2026);
      final pins = MemoryPinStore('123456');
      final verify = VerifyPin(pins, clock: () => now);

      for (var i = 0; i < 4; i++) {
        expect(await verify('000000'), isA<PinRejected>().having((r) => r.retryAfter, 'wait', isNull));
      }
      expect((await verify('000000') as PinRejected).retryAfter, const Duration(seconds: 30));
      expect((await verify('123456') as PinRejected).retryAfter, isNotNull, reason: 'blocked, even if right');

      now = now.add(const Duration(seconds: 31));
      expect((await verify('000000') as PinRejected).retryAfter, const Duration(minutes: 1));

      now = now.add(const Duration(minutes: 2));
      expect(await verify('123456'), isA<PinAccepted>());
      expect(pins.failures, 0);
    });
  });

  test('stored PIN is hashed and verified', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = SecureStoragePinStore();

    expect(await store.hasPin(), isFalse);
    await store.setPin('482913');

    expect(await store.verify('482913'), isTrue);
    expect(await store.verify('482914'), isFalse);
    expect(await const FlutterSecureStorage().readAll(), isNot(containsValue('482913')));
  });

  test('locks on return only after the auto-lock time', () async {
    var now = DateTime(2026);
    final settings = MemorySettingsRepository()..settings = const SecuritySettings(autoLock: AutoLock.oneMinute);
    final container = ProviderContainer(
      overrides: [
        ...testDependencies(settings: settings, locked: true),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    final lock = container.read(appLockProvider.notifier);
    await container.read(securitySettingsProvider.future);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(appLockProvider), LockStatus.locked);

    lock.unlock();
    lock.backgrounded();
    now = now.add(const Duration(seconds: 30));
    lock.foregrounded();
    expect(container.read(appLockProvider), LockStatus.unlocked);

    lock.backgrounded();
    now = now.add(const Duration(minutes: 2));
    lock.foregrounded();
    expect(container.read(appLockProvider), LockStatus.locked);
  });

  testWidgets('first run asks to create a PIN, then the app opens', (tester) async {
    usePhoneScreen(tester);
    final pins = MemoryPinStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: testDependencies(pins: pins, locked: true),
        child: const ShellyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Protege Shelly'), findsOneWidget);
    await typePin(tester, '246810');
    expect(find.text('Confirma el PIN'), findsOneWidget);
    await typePin(tester, '246811');
    expect(find.text('Los PIN no coinciden'), findsOneWidget);

    await typePin(tester, '246810');
    await typePin(tester, '246810');

    expect(pins.pin, '246810');
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Protege Shelly'), findsNothing);
  });

  testWidgets('lock screen rejects a wrong PIN and opens with the right one', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(ProviderScope(overrides: testDependencies(locked: true), child: const ShellyApp()));
    await tester.pumpAndSettle();

    expect(find.text('Shelly está bloqueado'), findsOneWidget);
    await typePin(tester, '111111');
    expect(find.text('PIN incorrecto'), findsOneWidget);

    await typePin(tester, '123456');
    expect(find.text('Shelly está bloqueado'), findsNothing);
  });

  testWidgets('unlocks with the fingerprint when it is enabled', (tester) async {
    final biometrics = FakeBiometrics()..available = true;
    final settings = MemorySettingsRepository()
      ..settings = const SecuritySettings(biometricUnlock: true, autoLock: AutoLock.immediately);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...testDependencies(biometrics: biometrics, settings: settings, locked: true)],
        child: const ShellyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Shelly está bloqueado'), findsNothing);
  });
}
