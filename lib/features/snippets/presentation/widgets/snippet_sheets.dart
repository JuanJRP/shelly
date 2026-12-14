import 'package:flutter/material.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/fields_dialog.dart';
import '../../../../shared/presentation/widgets/labeled_field.dart';
import '../../application/snippets_providers.dart';
import '../../domain/entities/snippet.dart';
import '../../domain/snippet_template.dart';
import '../../../../core/i18n.dart';

/// Creates or edits a snippet; closes once [save] succeeds.
Future<void> showSnippetEditor(
  BuildContext context, {
  Snippet? snippet,
  required Future<Result<Snippet>> Function(SnippetDraft draft) save,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _SnippetEditor(snippet: snippet, save: save),
);

class _SnippetEditor extends StatefulWidget {
  const _SnippetEditor({required this.snippet, required this.save});

  final Snippet? snippet;
  final Future<Result<Snippet>> Function(SnippetDraft draft) save;

  @override
  State<_SnippetEditor> createState() => _SnippetEditorState();
}

class _SnippetEditorState extends State<_SnippetEditor> {
  late final _name = TextEditingController(text: widget.snippet?.name);
  late final _command = TextEditingController(text: widget.snippet?.command);
  late bool _runOnConnect = widget.snippet?.runOnConnect ?? false;
  ValidationFailure? _error;

  @override
  void dispose() {
    _name.dispose();
    _command.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final result = await widget.save((name: _name.text, command: _command.text, runOnConnect: _runOnConnect));
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context);
      case Err(failure: final ValidationFailure failure):
        setState(() => _error = failure);
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.snippet == null ? tr('Nuevo snippet') : tr('Editar snippet'),
                style: ShellyText.title.copyWith(color: ShellyColors.ink),
              ),
              const SizedBox(height: 16),
              LabeledField(
                label: tr('Nombre'),
                controller: _name,
                hint: tr('Logs del servicio'),
                error: _error?.field == 'name' ? _error!.message : null,
              ),
              const SizedBox(height: 12),
              LabeledField(
                label: tr('Comando'),
                controller: _command,
                hint: tr('journalctl -u {{servicio}} -f'),
                mono: true,
                maxLines: 4,
                helper: tr('Usa {{nombre}} para pedir un valor al ejecutarlo'),
                error: _error?.field == 'command' ? _error!.message : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _runOnConnect,
                onChanged: (on) => setState(() => _runOnConnect = on),
                title: Text(tr('Ejecutar al conectar'), style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                subtitle: Text(
                  tr('En todos los hosts, si no tiene variables'),
                  style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: _submit, child: Text(tr('Guardar'))),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks for each `{{variable}}` and returns the command ready to run; null if cancelled.
Future<String?> fillSnippetVariables(BuildContext context, Snippet snippet) async {
  final names = snippetVariables(snippet.command);
  if (names.isEmpty) return snippet.command;
  final values = await showFieldsDialog(context, title: snippet.name, fields: names, confirm: tr('Ejecutar'));
  return values == null ? null : fillSnippet(snippet.command, values);
}
