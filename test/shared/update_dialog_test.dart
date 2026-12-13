import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/updates/application/updates_providers.dart';
import 'package:shelly/features/updates/domain/updates.dart';
import 'package:shelly/shared/presentation/widgets/update_dialog.dart';

class _FakeInstaller implements UpdateInstaller {
  _FakeInstaller(this.results);

  final List<bool> results;

  @override
  Future<bool> install(AppRelease release, {required void Function(double progress) onProgress}) async {
    onProgress(0.5);
    return results.removeAt(0);
  }
}

void main() {
  final release = (version: 'v9.9.9', download: Uri.parse('https://example.com/shelly.apk'));

  testWidgets('asks for install permission first, then closes once the installer opens', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          updateInstallerProvider.overrideWithValue(_FakeInstaller([false, true])),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) =>
                TextButton(onPressed: () => showUpdateDialog(context, release), child: const Text('abrir')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Hay una nueva versión'), findsOneWidget);

    await tester.tap(find.text('Actualizar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Permite instalar apps de Shelly'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Hay una nueva versión'), findsNothing);
  });
}
