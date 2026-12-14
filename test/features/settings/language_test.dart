import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/app/app.dart';
import 'package:shelly/core/i18n.dart';
import 'package:shelly/features/settings/domain/app_language.dart';

import '../../support/test_dependencies.dart';

void main() {
  tearDown(() => currentLanguage = Language.spanish);

  test('the device language is used when it is Spanish or English, English otherwise', () {
    expect(resolveLanguage(AppLanguage.system, 'es'), Language.spanish);
    expect(resolveLanguage(AppLanguage.system, 'en'), Language.english);
    expect(resolveLanguage(AppLanguage.system, 'fr'), Language.english);
    expect(resolveLanguage(AppLanguage.english, 'es'), Language.english);
    expect(resolveLanguage(AppLanguage.spanish, 'en'), Language.spanish);
  });

  testWidgets('switching to English in Settings changes the texts on screen and is saved', (tester) async {
    final store = MemoryLanguageStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: testDependencies(languageStore: store),
        child: const ShellyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Idioma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('SECURITY'), findsOneWidget);
    expect(find.text('Hosts'), findsOneWidget);
    expect(find.text('Sessions'), findsOneWidget);
    expect(store.saved, AppLanguage.english);
  });
}
