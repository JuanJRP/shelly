import 'package:flutter/material.dart';

import '../theme/shelly_colors.dart';

class ShellyCard extends StatelessWidget {
  const ShellyCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ShellyColors.border),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ShellyColors.surfaceRaised, ShellyColors.surfaceSunken],
        ),
        boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 20, offset: Offset(0, 8))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (final (i, child) in children.indexed) ...[
                if (i > 0) const Divider(height: 1, thickness: 1, color: ShellyColors.divider),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
