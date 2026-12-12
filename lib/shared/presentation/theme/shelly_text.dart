import 'package:flutter/painting.dart';

// The bundled fonts are variable, so the weight axis is set explicitly; fontWeight alone does not move it.
TextStyle _style(String family, double size, double lineHeight, FontWeight weight, {double letterSpacing = 0}) =>
    TextStyle(
      fontFamily: family,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      letterSpacing: letterSpacing,
    );

abstract final class ShellyText {
  static const sans = 'Inter';
  static const mono = 'JetBrains Mono';

  static final display = _style(sans, 28, 34, FontWeight.w700);
  static final title = _style(sans, 18, 24, FontWeight.w600);
  static final body = _style(sans, 15, 22, FontWeight.w400);
  static final bodySmall = _style(sans, 14, 20, FontWeight.w400);
  static final caption = _style(sans, 12, 16, FontWeight.w400);
  static final overline = _style(sans, 12, 16, FontWeight.w600, letterSpacing: 0.72);
  static final nav = _style(sans, 11, 14, FontWeight.w500);
  static final terminal = _style(mono, 12.5, 19, FontWeight.w400);
  static final data = _style(mono, 12, 16, FontWeight.w400);
  static final key = _style(mono, 13, 16, FontWeight.w500);
}
