import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/app/app.dart';
import 'package:shelly/features/hosts/application/hosts_providers.dart';
import 'package:shelly/features/terminal/application/open_sessions.dart';
import 'package:shelly/features/terminal/application/recent_targets.dart';
import 'package:shelly/features/terminal/domain/quick_connect.dart';

import '../../support/test_dependencies.dart';

void main() {
  testWidgets('lists open sessions, explains a bad target and closes them all', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: testDependencies(), child: const ShellyApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sesiones'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No hay sesiones abiertas'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'nas.lan -p 70000');
    await tester.tap(find.text('Conectar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Escribe usuario@host'), findsOneWidget);

    final container = ProviderScope.containerOf(tester.element(find.text('Sesiones').first));
    final id = container
        .read(openSessionsProvider.notifier)
        .open(quickHostId((username: 'juan', address: 'nas.lan', port: 22)));
    container.read(openSessionsProvider.notifier).rename(id, 'juan@nas.lan');
    await tester.pumpAndSettle();
    expect(find.text('juan@nas.lan'), findsOneWidget);
    expect(find.text('conectando'), findsOneWidget);

    await tester.tap(find.text('Cerrar todas'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cerrar todas').last);
    await tester.pumpAndSettle();
    expect(container.read(openSessionsProvider), isEmpty);
  });

  testWidgets('recent quick connections can be dropped from the list', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: testDependencies(), child: const ShellyApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sesiones'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.text('Sesiones').first));
    await container.read(recentTargetsProvider.notifier).add('pi@nas.lan');
    await tester.pumpAndSettle();
    expect(find.text('pi@nas.lan'), findsOneWidget);

    await tester.tap(find.byTooltip('Quitar pi@nas.lan'));
    await tester.pumpAndSettle();
    expect(find.text('pi@nas.lan'), findsNothing);
  });

  testWidgets('typing suggests saved hosts', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: testDependencies(), child: const ShellyApp()));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    await container.read(saveHostProvider)((
      alias: 'nas',
      address: '192.168.1.20',
      port: '22',
      username: 'juan',
      groupId: null,
      identityId: null,
      startupCommand: '',
      tags: '',
      jumpHostId: null,
      proxy: '',
      agentForwarding: false,
      mosh: false,
      telnet: false,
      terminalTheme: null,
      terminalFont: null,
      encoding: null,
      environment: '',
    ));
    await tester.tap(find.text('Sesiones'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'juan@192.168');
    await tester.pumpAndSettle();
    expect(find.text('nas'), findsOneWidget);
    expect(find.text('juan@192.168.1.20'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'otro');
    await tester.pumpAndSettle();
    expect(find.text('nas'), findsNothing);
  });
}
