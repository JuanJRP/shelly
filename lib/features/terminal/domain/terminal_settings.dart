import '../../../core/i18n.dart';

enum TerminalThemeId {
  graphite('Grafito'),
  midnight('Medianoche'),
  phosphor('Fósforo'),
  paper('Papel'),
  solarized('Solarizado'),
  amber('Ámbar');

  const TerminalThemeId(this._label);

  final String _label;

  String get label => tr(_label);
}

enum TerminalFont {
  jetBrainsMono('JetBrains Mono'),
  system('Monoespaciada del sistema');

  const TerminalFont(this._label);

  final String _label;

  String get label => tr(_label);
}

/// Keys the bar can show. `fn` swaps the symbols for F1-F12 and navigation keys.
const keyBarCatalog = [
  'esc', 'tab', 'ctrl', 'alt', 'fn', //
  '~', '/', '|', '-', '_', ':', '*', r'$', '`', '&', '<', '>', '"', "'", '{', '}', '[', ']', '=', '#', '!',
  'home', 'end', 'pgup', 'pgdn',
];

const defaultKeyBar = ['esc', 'tab', 'ctrl', 'alt', '~', '/', '|', '-', '_', ':', '*', r'$', 'fn'];

/// Device-local, like the rest of the app's look.
typedef TerminalSettings = ({
  TerminalThemeId theme,
  TerminalFont font,
  double fontSize,
  List<String> keys,
  bool haptics,

  /// Saves the output of every session, encrypted, to read it later.
  bool logSessions,

  /// Suggests commands from the host's history and the snippets while typing.
  bool suggestCommands,
});

const TerminalSettings defaultTerminalSettings = (
  theme: TerminalThemeId.graphite,
  font: TerminalFont.jetBrainsMono,
  fontSize: 12.5,
  keys: defaultKeyBar,
  haptics: true,
  logSessions: false,
  suggestCommands: true,
);

abstract interface class TerminalSettingsStore {
  Future<TerminalSettings?> load();

  Future<void> save(TerminalSettings settings);
}
