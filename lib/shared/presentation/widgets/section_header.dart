import 'package:flutter/material.dart';

import '../theme/shelly_colors.dart';
import '../theme/shelly_text.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.label, {super.key, this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final style = ShellyText.overline.copyWith(color: ShellyColors.inkMuted);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(
        children: [
          Text(label.toUpperCase(), style: style),
          if (trailing case final trailing?) ...[const SizedBox(width: 6), Text(trailing, style: style)],
        ],
      ),
    );
  }
}
