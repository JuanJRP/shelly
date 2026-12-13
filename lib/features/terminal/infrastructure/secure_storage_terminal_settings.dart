import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/terminal_settings.dart';

class SecureStorageTerminalSettings implements TerminalSettingsStore {
  const SecureStorageTerminalSettings([this._storage = const FlutterSecureStorage()]);

  static const _key = 'terminal_settings';

  final FlutterSecureStorage _storage;

  @override
  Future<TerminalSettings?> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    final data = jsonDecode(raw) as Map<String, Object?>;
    final defaults = defaultTerminalSettings;
    return (
      theme: TerminalThemeId.values.asNameMap()[data['theme']] ?? defaults.theme,
      font: TerminalFont.values.asNameMap()[data['font']] ?? defaults.font,
      fontSize: (data['fontSize'] as num?)?.toDouble() ?? defaults.fontSize,
      keys: [
        for (final key in (data['keys'] as List<Object?>?) ?? defaults.keys)
          if (keyBarCatalog.contains(key)) key! as String,
      ],
      haptics: data['haptics'] as bool? ?? defaults.haptics,
      logSessions: data['logSessions'] as bool? ?? defaults.logSessions,
      suggestCommands: data['suggestCommands'] as bool? ?? defaults.suggestCommands,
    );
  }

  @override
  Future<void> save(TerminalSettings settings) => _storage.write(
    key: _key,
    value: jsonEncode({
      'theme': settings.theme.name,
      'font': settings.font.name,
      'fontSize': settings.fontSize,
      'keys': settings.keys,
      'haptics': settings.haptics,
      'logSessions': settings.logSessions,
      'suggestCommands': settings.suggestCommands,
    }),
  );
}
