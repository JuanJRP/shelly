import 'package:flutter/material.dart';

import '../theme/shelly_colors.dart';
import '../theme/shelly_text.dart';
import '../../../core/i18n.dart';

/// One text field per name in [fields]; returns the values by name, or null if cancelled.
Future<Map<String, String>?> showFieldsDialog(
  BuildContext context, {
  required String title,
  required List<String> fields,
  required String confirm,
}) => showDialog<Map<String, String>>(
  context: context,
  builder: (_) => _FieldsDialog(title: title, fields: fields, confirm: confirm),
);

class _FieldsDialog extends StatefulWidget {
  const _FieldsDialog({required this.title, required this.fields, required this.confirm});

  final String title;
  final List<String> fields;
  final String confirm;

  @override
  State<_FieldsDialog> createState() => _FieldsDialogState();
}

class _FieldsDialogState extends State<_FieldsDialog> {
  late final _controllers = {for (final name in widget.fields) name: TextEditingController()};

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() =>
      Navigator.pop(context, {for (final MapEntry(:key, :value) in _controllers.entries) key: value.text});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, name) in widget.fields.indexed) ...[
              if (i > 0) const SizedBox(height: 10),
              TextField(
                controller: _controllers[name],
                autofocus: i == 0,
                autocorrect: false,
                style: ShellyText.terminal.copyWith(color: ShellyColors.ink),
                decoration: InputDecoration(labelText: name),
                onSubmitted: i == widget.fields.length - 1 ? (_) => _submit() : null,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton(onPressed: _submit, child: Text(widget.confirm)),
      ],
    );
  }
}
