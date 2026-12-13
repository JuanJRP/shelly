import 'package:flutter/material.dart';

import '../theme/shelly_colors.dart';
import '../theme/shelly_text.dart';

class OutlineTag extends StatelessWidget {
  const OutlineTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: ShellyColors.border),
      ),
      child: Text(
        label,
        style: ShellyText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w600, color: ShellyColors.inkSecondary),
      ),
    );
  }
}
