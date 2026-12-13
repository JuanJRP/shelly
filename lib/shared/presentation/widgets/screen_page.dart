import 'package:flutter/material.dart';

import '../theme/shelly_colors.dart';
import '../theme/shelly_text.dart';

class ScreenPage extends StatelessWidget {
  const ScreenPage({super.key, required this.title, this.action, this.child, this.fab, this.back});

  final String title;
  final Widget? action;
  final Widget? child;

  /// Label of the screen a back link above the title returns to.
  final String? back;

  /// Floats over the bottom right of [child]; lists under it need about 96 px of bottom padding.
  final Widget? fab;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (back case final back?)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 0, 0),
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).maybePop(),
                style: TextButton.styleFrom(
                  foregroundColor: ShellyColors.accent,
                  padding: const EdgeInsets.only(right: 8),
                ),
                icon: const Icon(Icons.chevron_left, size: 20),
                label: Text(back, style: ShellyText.bodySmall),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, back == null ? 16 : 0, 8, 16),
            child: Row(
              children: [
                Expanded(child: Text(title, style: ShellyText.display)),
                ?action,
              ],
            ),
          ),
          if (child case final child?)
            Expanded(
              child: fab == null
                  ? child
                  : Stack(
                      children: [
                        Positioned.fill(child: child),
                        Positioned(right: 20, bottom: 16, child: fab!),
                      ],
                    ),
            ),
        ],
      ),
    );
  }
}
