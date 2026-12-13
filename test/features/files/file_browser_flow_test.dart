import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shelly/app/app.dart';
import 'package:shelly/core/failure.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/connection/domain/services/ssh_connector.dart';
import 'package:shelly/features/hosts/domain/value_objects/proxy.dart';
import 'package:shelly/features/hosts/application/hosts_providers.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';

import '../../support/test_dependencies.dart';

RemoteEntry _file(String name, int size, DateTime modified) =>
    (name: name, isDirectory: false, size: size, permissions: 420, modified: modified);

RemoteEntry _dir(String name) =>
    (name: name, isDirectory: true, size: 0, permissions: 493, modified: DateTime(2026, 1, 1));

class _FakeServer implements RemoteFiles {
  final tree = <String, List<RemoteEntry>>{
    '/home/juan': [
      _dir('app'),
      _file('.env', 10, DateTime(2026, 5, 1)),
      _file('notes.txt', 2048, DateTime(2026, 3, 1)),
      _file('big.log', 900000, DateTime(2026, 2, 1)),
    ],
    '/home/juan/app': [_file('main.py', 30, DateTime(2026, 4, 1))],
  };

  @override
  Future<Result<String>> home() async => const Ok('/home/juan');

  @override
  Future<Result<List<RemoteEntry>>> list(String directory) async => switch (tree[directory]) {
    final entries? => Ok(entries),
    null => const Err(ConnectionFailure('No such file')),
  };

  @override
  Future<Result<Uint8List>> read(String path) => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeConnector implements SshConnector {
  @override
  Future<Result<RemoteFiles>> openFiles({required List<SshHop> route, ProxyEndpoint? proxy}) async => Ok(_FakeServer());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<String> _rowsInOrder(WidgetTester tester, List<String> names) {
  final shown = names.where((n) => find.text(n).evaluate().isNotEmpty).toList();
  return shown..sort((a, b) => tester.getTopLeft(find.text(a)).dy.compareTo(tester.getTopLeft(find.text(b)).dy));
}

Future<String> _saveHost(ProviderContainer container) async {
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
  return (saved as Ok<Host>).value.id;
}

void main() {
  testWidgets('browses a server: path, hidden files, order, search and typed paths', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: testDependencies(sshConnector: _FakeConnector()),
        child: const ShellyApp(),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    await _saveHost(container);
    await tester.tap(find.text('Archivos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('nas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remoto'));
    await tester.pumpAndSettle();

    const names = ['app', '.env', 'notes.txt', 'big.log', 'main.py'];
    expect(find.text('juan'), findsOneWidget);
    expect(_rowsInOrder(tester, names), ['app', 'big.log', 'notes.txt']);
    expect(find.text('rw-r--r--'), findsNWidgets(2));
    expect(find.text('2.0 KB'), findsOneWidget);

    Future<void> menu(String item) async {
      await tester.tap(find.byTooltip('Más opciones'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
    }

    await menu('Mostrar ocultos');
    expect(_rowsInOrder(tester, names), ['app', '.env', 'big.log', 'notes.txt']);
    await menu('Tamaño');
    expect(_rowsInOrder(tester, names), ['app', 'big.log', 'notes.txt', '.env']);
    await menu('Fecha');
    expect(_rowsInOrder(tester, names), ['app', '.env', 'notes.txt', 'big.log']);

    await tester.tap(find.byTooltip('Buscar en la carpeta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Buscar en esta carpeta'), 'NOTE');
    await tester.pumpAndSettle();
    expect(_rowsInOrder(tester, names), ['notes.txt']);
    await tester.tap(find.byTooltip('Cerrar búsqueda'));
    await tester.pumpAndSettle();

    await menu('Ir a una ruta');
    await tester.enterText(find.byType(TextField).last, '~/app');
    await tester.tap(find.text('Conectar'));
    await tester.pumpAndSettle();
    expect(find.text('main.py'), findsOneWidget);
    expect(find.text('notes.txt'), findsNothing);
    expect(find.text('app'), findsOneWidget, reason: 'the folder is now the last crumb');

    await tester.tap(find.text('juan'));
    await tester.pumpAndSettle();
    expect(_rowsInOrder(tester, names), ['app', '.env', 'notes.txt', 'big.log']);
  });

  testWidgets('opens in the folder it is given, or at home when that folder is gone', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: testDependencies(sshConnector: _FakeConnector()),
        child: const ShellyApp(),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold).first);
    final id = await _saveHost(ProviderScope.containerOf(context));

    unawaited(GoRouter.of(context).push('/files/$id?path=${Uri.encodeQueryComponent('/home/juan/app')}'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remoto'));
    await tester.pumpAndSettle();
    expect(find.text('main.py'), findsOneWidget);

    unawaited(GoRouter.of(context).pushReplacement('/files/$id?path=/gone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remoto'));
    await tester.pumpAndSettle();
    expect(find.text('notes.txt'), findsOneWidget);
  });
}
