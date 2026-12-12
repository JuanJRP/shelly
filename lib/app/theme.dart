import 'package:flutter/material.dart';

import '../shared/presentation/theme/shelly_colors.dart';
import '../shared/presentation/theme/shelly_text.dart';

final shellyTheme = ThemeData(
  brightness: Brightness.dark,
  fontFamily: ShellyText.sans,
  scaffoldBackgroundColor: ShellyColors.bg,
  dividerColor: ShellyColors.divider,
  colorScheme: const ColorScheme.dark(
    primary: ShellyColors.accent,
    onPrimary: ShellyColors.onAccent,
    secondary: ShellyColors.accent,
    onSecondary: ShellyColors.onAccent,
    surface: ShellyColors.bg,
    onSurface: ShellyColors.ink,
    error: ShellyColors.danger,
    outline: ShellyColors.border,
  ),
  textTheme: TextTheme(
    headlineMedium: ShellyText.display,
    titleMedium: ShellyText.title,
    bodyLarge: ShellyText.body,
    bodyMedium: ShellyText.bodySmall,
    bodySmall: ShellyText.caption,
    labelSmall: ShellyText.nav,
  ).apply(bodyColor: ShellyColors.ink, displayColor: ShellyColors.ink),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: ShellyColors.surfaceSunken,
    indicatorColor: ShellyColors.accentTint,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => ShellyText.nav.copyWith(
        color: states.contains(WidgetState.selected) ? ShellyColors.accent : ShellyColors.inkMuted,
      ),
    ),
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        size: 22,
        color: states.contains(WidgetState.selected) ? ShellyColors.accent : ShellyColors.inkMuted,
      ),
    ),
  ),
);
