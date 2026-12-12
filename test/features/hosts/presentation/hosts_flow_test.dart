import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/app/app.dart';
import 'package:shelly/app/dependencies.dart';

import '../../../support/memory_vault_store.dart';

void main() {
  testWidgets('creates a host in a new group, then deletes it', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: dependencies(MemoryVaultStore()), child: const ShellyApp()));
    await tester.pumpAndSettle();

    expect(find.text('Todavía no hay hosts'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Nuevo host'));
    await tester.pumpAndSettle();

    Finder field(String label) => find.descendant(
      of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
      matching: find.byType(TextField),
    );
    await tester.enterText(field('Alias'), 'nas');
    await tester.enterText(field('Dirección'), 'nas.lan');
    await tester.enterText(field('Puerto'), '2222');
    await tester.enterText(field('Usuario'), 'admin');

    await tester.tap(find.text('Sin grupo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nuevo grupo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Casa');
    await tester.tap(find.text('Crear'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('CASA'), findsOneWidget);
    expect(find.text('nas'), findsOneWidget);
    expect(find.text('admin@nas.lan:2222'), findsOneWidget);

    await tester.longPress(find.text('nas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('Todavía no hay hosts'), findsOneWidget);
  });

  testWidgets('shows the field error when the port is invalid', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: dependencies(MemoryVaultStore()), child: const ShellyApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nuevo host'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(1), 'nas.lan');
    await tester.enterText(find.byType(TextField).at(2), '0');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('El puerto debe estar entre 1 y 65535'), findsOneWidget);
  });
}
