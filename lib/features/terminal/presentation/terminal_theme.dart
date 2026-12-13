import 'package:flutter/painting.dart';
import 'package:xterm/xterm.dart';

import '../../../shared/presentation/theme/shelly_colors.dart';
import '../../../shared/presentation/theme/shelly_text.dart';
import '../domain/terminal_settings.dart';

const shellyTerminalStyle = TerminalStyle(fontFamily: ShellyText.mono, fontSize: 12.5, height: 19 / 12.5);

const shellyTerminalTheme = TerminalTheme(
  cursor: ShellyColors.accent,
  selection: Color(0x4DF0A43A),
  foreground: ShellyColors.inkSecondary,
  background: ShellyColors.terminalBg,
  black: Color(0xFF2A2F37),
  red: ShellyColors.danger,
  green: ShellyColors.success,
  yellow: ShellyColors.accent,
  blue: ShellyColors.info,
  magenta: Color(0xFFC792EA),
  cyan: ShellyColors.groupTeal,
  white: ShellyColors.inkSecondary,
  brightBlack: ShellyColors.inkMuted,
  brightRed: Color(0xFFFF8A7A),
  brightGreen: Color(0xFF6FD9A3),
  brightYellow: ShellyColors.accentLight,
  brightBlue: Color(0xFF8FBDF5),
  brightMagenta: Color(0xFFD7AEF2),
  brightCyan: Color(0xFF7FD8DE),
  brightWhite: ShellyColors.ink,
  searchHitBackground: Color(0x66F0A43A),
  searchHitBackgroundCurrent: ShellyColors.accent,
  searchHitForeground: ShellyColors.onAccent,
);

const _midnight = TerminalTheme(
  cursor: Color(0xFF7AA7FF),
  selection: Color(0x4D7AA7FF),
  foreground: Color(0xFFC9D4F0),
  background: Color(0xFF0E1424),
  black: Color(0xFF1C2438),
  red: Color(0xFFF2777A),
  green: Color(0xFF8FD18B),
  yellow: Color(0xFFF2C46D),
  blue: Color(0xFF7AA7FF),
  magenta: Color(0xFFC59CF2),
  cyan: Color(0xFF6FD3E0),
  white: Color(0xFFC9D4F0),
  brightBlack: Color(0xFF56617D),
  brightRed: Color(0xFFFF9C9E),
  brightGreen: Color(0xFFADE6A9),
  brightYellow: Color(0xFFFFD98F),
  brightBlue: Color(0xFFA3C2FF),
  brightMagenta: Color(0xFFDABBFA),
  brightCyan: Color(0xFF98E4EE),
  brightWhite: Color(0xFFEEF2FC),
  searchHitBackground: Color(0x667AA7FF),
  searchHitBackgroundCurrent: Color(0xFF7AA7FF),
  searchHitForeground: Color(0xFF0E1424),
);

const _phosphor = TerminalTheme(
  cursor: Color(0xFF5CFF8A),
  selection: Color(0x4D5CFF8A),
  foreground: Color(0xFF7CE89A),
  background: Color(0xFF050A06),
  black: Color(0xFF0F1A12),
  red: Color(0xFFE8705F),
  green: Color(0xFF5CFF8A),
  yellow: Color(0xFFD6E86A),
  blue: Color(0xFF5FB8A8),
  magenta: Color(0xFFA8D88A),
  cyan: Color(0xFF6FE8C8),
  white: Color(0xFF7CE89A),
  brightBlack: Color(0xFF3A5C43),
  brightRed: Color(0xFFFF9585),
  brightGreen: Color(0xFF9CFFB6),
  brightYellow: Color(0xFFEBFA9A),
  brightBlue: Color(0xFF8AD8CA),
  brightMagenta: Color(0xFFC4EDAA),
  brightCyan: Color(0xFF9CF5DD),
  brightWhite: Color(0xFFC8FFD6),
  searchHitBackground: Color(0x665CFF8A),
  searchHitBackgroundCurrent: Color(0xFF5CFF8A),
  searchHitForeground: Color(0xFF050A06),
);

const _paper = TerminalTheme(
  cursor: Color(0xFFB0661A),
  selection: Color(0x40B0661A),
  foreground: Color(0xFF2B2A27),
  background: Color(0xFFF6F3EC),
  black: Color(0xFF2B2A27),
  red: Color(0xFFB3362B),
  green: Color(0xFF3F7D3A),
  yellow: Color(0xFF946200),
  blue: Color(0xFF2F5E9E),
  magenta: Color(0xFF8A3F8F),
  cyan: Color(0xFF1F7A7A),
  white: Color(0xFFD9D4C7),
  brightBlack: Color(0xFF77736A),
  brightRed: Color(0xFFD14A3E),
  brightGreen: Color(0xFF52994C),
  brightYellow: Color(0xFFB37A0F),
  brightBlue: Color(0xFF4275BA),
  brightMagenta: Color(0xFFA554AB),
  brightCyan: Color(0xFF2D9696),
  brightWhite: Color(0xFFFFFFFF),
  searchHitBackground: Color(0x55B0661A),
  searchHitBackgroundCurrent: Color(0xFFB0661A),
  searchHitForeground: Color(0xFFF6F3EC),
);

TerminalTheme terminalThemeFor(TerminalThemeId id) => switch (id) {
  TerminalThemeId.graphite => shellyTerminalTheme,
  TerminalThemeId.midnight => _midnight,
  TerminalThemeId.phosphor => _phosphor,
  TerminalThemeId.paper => _paper,
};

TerminalStyle terminalStyleFor(TerminalSettings settings) => TerminalStyle(
  fontFamily: switch (settings.font) {
    TerminalFont.jetBrainsMono => ShellyText.mono,
    TerminalFont.system => 'monospace',
  },
  fontSize: settings.fontSize,
  height: shellyTerminalStyle.height,
);
