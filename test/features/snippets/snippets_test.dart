import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/app/app.dart';
import 'package:shelly/core/failure.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/snippets/application/snippets_providers.dart';
import 'package:shelly/features/snippets/domain/snippet_template.dart';
import 'package:shelly/features/snippets/infrastructure/vault_snippet_repository.dart';

import '../../support/memory_vault_store.dart';
import '../../support/test_dependencies.dart';

void main() {
  test('finds and fills variables', () {
    const command = 'journalctl -u {{servicio}} -f -n {{ lineas }} # {{servicio}}';
    expect(snippetVariables(command), ['servicio', 'lineas']);
    expect(fillSnippet(command, {'servicio': 'nginx', 'lineas': '50'}), 'journalctl -u nginx -f -n 50 # nginx');
  });

  test('on-connect commands start with the host command and skip snippets with variables', () async {
    final repository = VaultSnippetRepository(MemoryVaultStore());
    final save = SaveSnippet(repository);
    okValue(await save((name: 'tmux', command: 'tmux new -A -s main', runOnConnect: true)));
    okValue(await save((name: 'logs', command: 'journalctl -u {{s}}', runOnConnect: true)));
    okValue(await save((name: 'df', command: 'df -h', runOnConnect: false)));

    expect(await LoadOnConnectCommands(repository)(startupCommand: ' cd /srv '), ['cd /srv', 'tmux new -A -s main']);
    expect(
      await save((name: ' ', command: 'ls', runOnConnect: false)),
      isA<Err<Object>>().having((e) => (e.failure as ValidationFailure).field, 'field', 'name'),
    );
  });

  testWidgets('creates a snippet from Ajustes', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: testDependencies(), child: const ShellyApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajustes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Snippets'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Nuevo snippet'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Espacio en disco');
    await tester.enterText(find.byType(TextField).last, 'df -h /');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Espacio en disco'), findsOneWidget);
    expect(find.text('df -h /'), findsOneWidget);
  });
}
