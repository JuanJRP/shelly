import 'package:flutter/material.dart';

import '../theme/shelly_colors.dart';

/// The app background from the design: graphite with an amber glow in the top right corner.
class ShellyBackdrop extends StatelessWidget {
  const ShellyBackdrop({super.key, required this.child});

  final Widget child;

  static const _glow = BoxDecoration(
    gradient: RadialGradient(
      center: Alignment(0.7, -1.1),
      radius: 1,
      colors: [Color(0x21F0A43A), Color(0x00F0A43A)],
      stops: [0, 0.6],
      transform: _Ellipse(),
    ),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: ShellyColors.bg,
    child: DecoratedBox(decoration: _glow, child: child),
  );
}

/// Stretches the circle into the design's ellipse: 140% of the width across and 45% of the height down.
class _Ellipse extends GradientTransform {
  const _Ellipse();

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final center = Alignment(0.7, -1.1).withinRect(bounds);
    final side = bounds.shortestSide;
    return Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(1.4 * bounds.width / side, 0.45 * bounds.height / side, 1, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
  }
}
