import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/app/app.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/connection/domain/entities/port_forward_rule.dart';
import 'package:shelly/features/connection/domain/services/ssh_connector.dart';
import 'package:shelly/features/terminal/application/open_sessions.dart';
import 'package:shelly/features/terminal/domain/local_shell.dart';

import '../../support/test_dependencies.dart';

class _IdleShell implements ShellSession {
  final _done = Completer<void>();

  @override
  Stream<List<int>> get output => const Stream.empty();
  @override
  Future<void> get done => _done.future;
  @override
  int? get exitCode => null;
  @override
  void write(List<int> data) {}
  @override
  void resize(int columns, int rows) {}
  @override
  Future<Result<void>> startForward(PortForwardRule rule) async => const Ok(null);
  @override
  Future<Duration?> ping() async => null;

  @override
  void close() {
    if (!_done.isCompleted) _done.complete();
  }
}

class _IdleLocalShell implements LocalShell {
  @override
  Future<Result<ShellSession>> start({required int columns, required int rows}) async => Ok(_IdleShell());
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('the dock opens the panel, starts another session and switches between them', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: testDependencies(localShell: _IdleLocalShell()),
        child: const ShellyApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sesiones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shell local'));
    await _settle(tester);

    expect(find.text('Este dispositivo'), findsWidgets);
    await tester.tap(find.byTooltip('Panel de la terminal'));
    await _settle(tester);
    expect(find.text('Teclas'), findsOneWidget);
    expect(find.text('Personalizar'), findsOneWidget);
    await tester.tap(find.text('Historial'));
    await _settle(tester);
    expect(find.textContaining('comandos que ejecutes'), findsOneWidget);
    await tester.tap(find.text('Apariencia'));
    await _settle(tester);
    expect(find.bySemanticsLabel('Tema Papel'), findsOneWidget);
    expect(find.text('Guardar para el host'), findsNothing);

    await tester.tap(find.byTooltip('Nueva sesión'));
    await _settle(tester);
    expect(find.textContaining('Otra terminal en'), findsNothing);
    await tester.tap(find.text('Shell local'));
    await _settle(tester);

    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).last));
    expect(container.read(openSessionsProvider), hasLength(2));
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byTooltip('Cerrar sesión'));
    await _settle(tester);
    expect(container.read(openSessionsProvider), hasLength(1));
  });

  testWidgets('a dropped session reconnects from its card', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: testDependencies(localShell: _IdleLocalShell()),
        child: const ShellyApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sesiones'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.text('Sesiones').first));
    final sessions = container.read(openSessionsProvider.notifier);
    final id = sessions.open(localShellHostId);
    sessions.setStatus(id, SessionStatus.disconnected);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Reconectar Sesión'));
    await _settle(tester);

    expect(sessions.byId(id)!.status, SessionStatus.connected);
    expect(find.text('Este dispositivo'), findsWidgets);
  });
}
