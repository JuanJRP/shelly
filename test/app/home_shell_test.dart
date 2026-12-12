import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/app/app.dart';
import 'package:shelly/app/dependencies.dart';

import '../support/memory_vault_store.dart';

void main() {
  testWidgets('starts on Hosts and switches tabs from the bottom bar', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: dependencies(MemoryVaultStore()), child: const ShellyApp()));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Hosts'), findsNWidgets(2));

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    expect(find.text('Ajustes'), findsNWidgets(2));
    expect(find.text('Hosts'), findsOneWidget);
  });
}
