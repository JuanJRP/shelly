import 'package:flutter/material.dart';

import '../theme/shelly_colors.dart';
import '../theme/shelly_text.dart';
import '../../../core/i18n.dart';

class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.mono = false,
    this.obscure = false,
    this.keyboardType,
    this.error,
    this.helper,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool mono;
  final bool obscure;
  final TextInputType? keyboardType;
  final String? error;
  final String? helper;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final textStyle = mono ? ShellyText.terminal.copyWith(fontSize: maxLines > 1 ? 12 : 15) : ShellyText.body;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ShellyText.caption.copyWith(color: ShellyColors.inkSecondary)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboardType ?? (maxLines > 1 ? TextInputType.multiline : null),
            obscureText: obscure,
            autocorrect: false,
            enableSuggestions: false,
            maxLines: maxLines,
            style: textStyle.copyWith(color: ShellyColors.ink),
            decoration: InputDecoration(hintText: hint, errorText: error, helperText: helper, helperMaxLines: 2),
          ),
        ],
      ),
    );
  }
}

class PickerField extends StatelessWidget {
  const PickerField({super.key, required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ShellyText.caption.copyWith(color: ShellyColors.inkSecondary)),
          const SizedBox(height: 6),
          Material(
            color: ShellyColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: ShellyColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              title: Text(value, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
              trailing: const Icon(Icons.chevron_right, color: ShellyColors.inkMuted),
              onTap: onTap,
            ),
          ),
        ],
      ),
    );
  }
}

class FormHeader extends StatelessWidget {
  const FormHeader({super.key, required this.title, required this.actionLabel, required this.onAction});

  final String title;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final enabled = onAction != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: tr('Cancelar'),
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close, size: 20, color: ShellyColors.inkSecondary),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(title, style: ShellyText.title.copyWith(color: ShellyColors.ink)),
          ),
          Opacity(
            opacity: enabled ? 1 : 0.5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [ShellyColors.accentLight, ShellyColors.accentDark],
                ),
                boxShadow: enabled
                    ? const [BoxShadow(color: Color(0x47F0A43A), blurRadius: 18, offset: Offset(0, 6))]
                    : null,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onAction,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    child: Text(
                      actionLabel,
                      style: ShellyText.bodySmall.copyWith(color: ShellyColors.onAccent, fontWeight: FontWeight.w600),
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
