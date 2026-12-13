import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shelly/app/app.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/connection/domain/entities/port_forward_rule.dart';
import 'package:shelly/features/connection/domain/services/ssh_connector.dart';
import 'package:shelly/features/hosts/application/hosts_providers.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';
import 'package:shelly/features/hosts/domain/value_objects/proxy.dart';
import 'package:shelly/features/snippets/application/snippets_providers.dart';
import 'package:shelly/features/snippets/domain/entities/snippet.dart';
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

class _ShellConnector implements SshConnector {
  @override
  Future<Result<ShellSession>> connect({
    required List<SshHop> route,
    ProxyEndpoint? proxy,
    List<String> forwardedAgentKeys = const [],
    bool mosh = false,
    Map<String, String> environment = const {},
    required int columns,
    required int rows,
    Future<void> Function(String output)? onSystemInfo,
  }) async => Ok(_IdleShell());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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

  testWidgets('a command from the history becomes a snippet', (tester) async {
    final history = MemoryCommandHistory();
    await tester.pumpWidget(
      ProviderScope(
        overrides: testDependencies(sshConnector: _ShellConnector(), commandHistory: history),
        child: const ShellyApp(),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold).first);
    final container = ProviderScope.containerOf(context);
    final saved = await container.read(saveHostProvider)((
      alias: 'nas',
      address: 'nas.lan',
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
    final hostId = (saved as Ok<Host>).value.id;
    history.saved[hostId] = ['journalctl -fu api', 'df -h'];
    unawaited(GoRouter.of(context).push('/terminal/${container.read(openSessionsProvider.notifier).open(hostId)}'));
    await _settle(tester);

    await tester.tap(find.byTooltip('Panel de la terminal'));
    await _settle(tester);
    await tester.tap(find.text('Historial'));
    await _settle(tester);
    await tester.tap(find.byTooltip('Guardar journalctl -fu api como snippet'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Logs de la API');
    await tester.tap(find.text('Guardar'));
    await _settle(tester);

    final snippets = (await container.read(snippetRepositoryProvider).getAll() as Ok<List<Snippet>>).value;
    expect([for (final s in snippets) (s.name, s.command)], [('Logs de la API', 'journalctl -fu api')]);
  });
}
