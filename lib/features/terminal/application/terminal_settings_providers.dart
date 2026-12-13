import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/command_history.dart';
import '../domain/local_shell.dart';
import '../domain/serial.dart';
import '../domain/session_log.dart';
import '../domain/terminal_settings.dart';

// Bound in app/dependencies.dart.
final terminalSettingsStoreProvider = Provider<TerminalSettingsStore>(
  (_) => throw UnimplementedError('terminalSettingsStoreProvider must be overridden'),
);

final terminalSettingsProvider = NotifierProvider<TerminalSettingsController, TerminalSettings>(
  TerminalSettingsController.new,
);

/// Starts with the defaults so the terminal can draw at once, then switches to the saved settings.
class TerminalSettingsController extends Notifier<TerminalSettings> {
  static const minFontSize = 9.0;
  static const maxFontSize = 22.0;

  bool _changed = false;

  @override
  TerminalSettings build() {
    unawaited(_load());
    return defaultTerminalSettings;
  }

  Future<void> _load() async {
    final saved = await ref.read(terminalSettingsStoreProvider).load();
    if (saved != null && ref.mounted && !_changed) state = saved;
  }

  void change({
    TerminalThemeId? theme,
    TerminalFont? font,
    double? fontSize,
    List<String>? keys,
    bool? haptics,
    bool? logSessions,
    bool? suggestCommands,
  }) {
    _changed = true;
    state = (
      theme: theme ?? state.theme,
      font: font ?? state.font,
      fontSize: (fontSize ?? state.fontSize).clamp(minFontSize, maxFontSize),
      keys: keys ?? state.keys,
      haptics: haptics ?? state.haptics,
      logSessions: logSessions ?? state.logSessions,
      suggestCommands: suggestCommands ?? state.suggestCommands,
    );
    unawaited(ref.read(terminalSettingsStoreProvider).save(state));
  }
}

// Bound in app/dependencies.dart.
final sessionLogStoreProvider = Provider<SessionLogStore>(
  (_) => throw UnimplementedError('sessionLogStoreProvider must be overridden'),
);

// Bound in app/dependencies.dart.
final commandHistoryStoreProvider = Provider<CommandHistoryStore>(
  (_) => throw UnimplementedError('commandHistoryStoreProvider must be overridden'),
);

// Bound in app/dependencies.dart.
final localShellProvider = Provider<LocalShell>(
  (_) => throw UnimplementedError('localShellProvider must be overridden'),
);
final serialPortsProvider = Provider<SerialPorts>(
  (_) => throw UnimplementedError('serialPortsProvider must be overridden'),
);
