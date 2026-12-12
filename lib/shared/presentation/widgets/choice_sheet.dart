import 'package:flutter/material.dart';

import '../theme/shelly_colors.dart';
import '../theme/shelly_text.dart';

typedef Choice<T> = ({T value, String label, String? detail, bool selected});

/// Returns a record so that picking a null value can be told apart from dismissing the sheet.
Future<({T value})?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<Choice<T>> choices,
  String? actionLabel,
  T? actionValue,
}) {
  return showModalBottomSheet<({T value})>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(title, style: ShellyText.title.copyWith(color: ShellyColors.ink)),
            ),
            for (final choice in choices)
              ListTile(
                minTileHeight: 52,
                title: Text(choice.label, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                subtitle: choice.detail == null
                    ? null
                    : Text(choice.detail!, style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted)),
                trailing: choice.selected ? const Icon(Icons.check, color: ShellyColors.accent) : null,
                tileColor: choice.selected ? ShellyColors.accentTint : null,
                onTap: () => Navigator.pop(context, (value: choice.value)),
              ),
            if (actionLabel != null)
              ListTile(
                minTileHeight: 52,
                leading: const Icon(Icons.add, color: ShellyColors.accent),
                title: Text(actionLabel, style: ShellyText.body.copyWith(color: ShellyColors.accent)),
                onTap: () => Navigator.pop(context, (value: actionValue as T)),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}
