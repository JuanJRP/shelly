import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/application/terminal_settings_providers.dart';
import 'package:shelly/features/terminal/domain/terminal_settings.dart';

import '../../support/test_dependencies.dart';

void main() {
  test('loads saved settings, clamps the size and saves changes', () async {
    final store = MemoryTerminalSettings()
      ..saved = (
        theme: TerminalThemeId.paper,
        font: TerminalFont.system,
        fontSize: 14,
        keys: const ['esc', 'ctrl'],
        haptics: false,
        logSessions: true,
        suggestCommands: false,
      );
    final container = ProviderContainer(overrides: [terminalSettingsStoreProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);

    expect(container.read(terminalSettingsProvider), defaultTerminalSettings);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(terminalSettingsProvider).theme, TerminalThemeId.paper);

    container.read(terminalSettingsProvider.notifier).change(fontSize: 99);
    expect(container.read(terminalSettingsProvider).fontSize, TerminalSettingsController.maxFontSize);
    expect(store.saved?.fontSize, TerminalSettingsController.maxFontSize);
    expect(store.saved?.keys, ['esc', 'ctrl']);
  });
}
