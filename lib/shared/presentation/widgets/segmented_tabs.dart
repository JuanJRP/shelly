import 'package:flutter/material.dart';

import '../theme/shelly_colors.dart';
import '../theme/shelly_text.dart';

class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({super.key, required this.segments, required this.selected, required this.onChanged});

  final List<(T, String)> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ShellyColors.border),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ShellyColors.surfaceRaised, ShellyColors.surfaceSunken],
        ),
        boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 20, offset: Offset(0, 8))],
      ),
      child: Row(
        children: [
          for (final (value, label) in segments)
            Expanded(
              child: Semantics(
                selected: value == selected,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onChanged(value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == selected ? const Color(0xFF2C323B) : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: value == selected
                          ? const [BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 2))]
                          : null,
                    ),
                    child: Text(
                      label,
                      style: ShellyText.bodySmall.copyWith(
                        fontSize: 13,
                        color: value == selected ? ShellyColors.ink : ShellyColors.inkMuted,
                        fontWeight: value == selected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
