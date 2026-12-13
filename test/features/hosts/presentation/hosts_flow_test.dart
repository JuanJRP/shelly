import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/app/app.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';
import 'package:shelly/features/hosts/domain/value_objects/hostname.dart';
import 'package:shelly/features/hosts/infrastructure/vault_host_repository.dart';
import 'package:shelly/features/terminal/application/open_sessions.dart';

import '../../../support/memory_vault_store.dart';
import '../../../support/test_dependencies.dart';

void main() {
  testWidgets('creates a host in a new group, then deletes it', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: testDependencies(), child: const ShellyApp()));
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
    expect(find.text('SSH · admin'), findsOneWidget);

    await tester.longPress(find.text('nas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('Todavía no hay hosts'), findsOneWidget);
  });

  testWidgets('shows the field error when the port is invalid', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: testDependencies(), child: const ShellyApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nuevo host'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(1), 'nas.lan');
    await tester.enterText(find.byType(TextField).at(2), '0');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('El puerto debe estar entre 1 y 65535'), findsOneWidget);
  });

  testWidgets('lists open sessions under their host and closes them from its menu', (tester) async {
    final vault = MemoryVaultStore();
    okValue(
      await VaultHostRepository(vault).save(
        Host(id: 'h', alias: 'nas', address: okValue(Hostname.create('nas.lan')), username: 'admin', system: 'debian'),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: testDependencies(vault: vault),
        child: const ShellyApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('SSH · admin · Debian'), findsOneWidget);

    final container = ProviderScope.containerOf(tester.element(find.text('nas')));
    container.read(openSessionsProvider.notifier)
      ..open('h')
      ..open('h');
    await tester.pumpAndSettle();
    expect(find.text('Sesión 1'), findsOneWidget);
    expect(find.text('Sesión 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Opciones de nas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar las 2 sesiones'));
    await tester.pumpAndSettle();

    expect(find.text('Sesión 1'), findsNothing);
    expect(container.read(openSessionsProvider), isEmpty);
  });
}
