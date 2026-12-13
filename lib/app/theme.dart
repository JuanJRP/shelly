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
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: ShellyColors.surface,
    hintStyle: ShellyText.body.copyWith(color: ShellyColors.inkMuted),
    errorStyle: ShellyText.caption.copyWith(color: ShellyColors.danger),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: _fieldBorder(ShellyColors.border),
    enabledBorder: _fieldBorder(ShellyColors.border),
    focusedBorder: _fieldBorder(ShellyColors.accent),
    errorBorder: _fieldBorder(ShellyColors.danger),
    focusedErrorBorder: _fieldBorder(ShellyColors.danger),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: ShellyColors.accent,
      textStyle: ShellyText.body,
      minimumSize: const Size(44, 44),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: ShellyColors.accent,
      foregroundColor: ShellyColors.onAccent,
      textStyle: ShellyText.body.copyWith(
        fontWeight: FontWeight.w600,
        fontVariations: const [FontVariation('wght', 600)],
      ),
      minimumSize: const Size(44, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: ShellyColors.surfaceOverlay,
    modalBarrierColor: ShellyColors.scrim,
    showDragHandle: true,
    dragHandleColor: ShellyColors.surfaceKey,
    dragHandleSize: Size(40, 4),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: ShellyColors.surfaceOverlay,
    barrierColor: ShellyColors.scrim,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    titleTextStyle: ShellyText.title.copyWith(color: ShellyColors.ink),
  ),
  snackBarTheme: SnackBarThemeData(
    backgroundColor: ShellyColors.surfaceOverlay,
    contentTextStyle: ShellyText.bodySmall.copyWith(color: ShellyColors.ink),
    behavior: SnackBarBehavior.floating,
    actionTextColor: ShellyColors.accent,
  ),
  switchTheme: SwitchThemeData(
    thumbColor: const WidgetStatePropertyAll(Color(0xFFF4F5F7)),
    trackColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected) ? ShellyColors.accent : ShellyColors.surfaceKey,
    ),
    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
  ),
  chipTheme: ChipThemeData(
    showCheckmark: false,
    shape: const StadiumBorder(),
    side: WidgetStateBorderSide.resolveWith(
      (states) =>
          states.contains(WidgetState.selected) ? BorderSide.none : const BorderSide(color: ShellyColors.border),
    ),
    color: WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.selected) ? ShellyColors.accent : Colors.transparent,
    ),
    labelStyle: WidgetStateTextStyle.resolveWith(
      (states) => ShellyText.bodySmall.copyWith(
        fontSize: 13,
        color: states.contains(WidgetState.selected) ? ShellyColors.onAccent : ShellyColors.inkSecondary,
        fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
      ),
    ),
  ),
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

OutlineInputBorder _fieldBorder(Color color) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(12),
  borderSide: BorderSide(color: color),
);
