import 'package:flutter/painting.dart';
import 'package:xterm/xterm.dart';

import '../../../shared/presentation/theme/shelly_colors.dart';
import '../../../shared/presentation/theme/shelly_text.dart';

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
