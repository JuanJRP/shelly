import 'package:flutter/material.dart';

import '../theme/shelly_colors.dart';

class ShellyFab extends StatelessWidget {
  const ShellyFab({super.key, required this.tooltip, required this.onPressed, this.icon = Icons.add});

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [ShellyColors.accentLight, ShellyColors.accentDark],
            ),
            boxShadow: const [BoxShadow(color: Color(0x59F0A43A), blurRadius: 28, offset: Offset(0, 10))],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onPressed,
              child: SizedBox.square(dimension: 56, child: Icon(icon, size: 26, color: ShellyColors.bg)),
            ),
          ),
        ),
      ),
    );
  }
}
