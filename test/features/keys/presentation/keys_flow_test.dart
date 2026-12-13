import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/app/app.dart';

import '../../../support/test_dependencies.dart';

void main() {
  testWidgets('generates a key and creates an identity that uses it', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: testDependencies(), child: const ShellyApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Claves'));
    await tester.pumpAndSettle();

    expect(find.text('Identidades'), findsNothing);
    await tester.tap(find.byTooltip('Añadir clave o identidad'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generar clave'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'deploy');
    await tester.tap(find.widgetWithText(FilledButton, 'Generar'));
    // Key generation runs in a real isolate, outside the fake clock.
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
    await tester.pumpAndSettle();

    expect(find.text('deploy'), findsOneWidget);
    expect(find.text('ED25519'), findsOneWidget);
    expect(find.textContaining('SHA256:'), findsOneWidget);

    await tester.tap(find.byTooltip('Añadir clave o identidad'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nueva identidad'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'admin');
    await tester.tap(find.text('Sin clave'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('deploy').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('admin'), findsOneWidget);
    expect(find.text('admin · deploy'), findsOneWidget);
    expect(find.text('ED25519'), findsOneWidget);
  });
}
