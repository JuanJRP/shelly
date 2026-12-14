import 'package:flutter/material.dart';

import '../../../../core/failure.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../core/i18n.dart';

/// Edits a remote text file; [save] writes it back to the server.
class TextEditorScreen extends StatefulWidget {
  const TextEditorScreen({super.key, required this.name, required this.text, required this.save});

  final String name;
  final String text;
  final Future<Failure?> Function(String text) save;

  @override
  State<TextEditorScreen> createState() => _TextEditorScreenState();
}

class _TextEditorScreenState extends State<TextEditorScreen> {
  late final _controller = TextEditingController(text: widget.text);
  var _saved = true;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (_saved) setState(() => _saved = false);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final failure = await widget.save(_controller.text);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = failure == null;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure?.message ?? tr('Guardado'))));
  }

  Future<bool> _discard() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr('¿Salir sin guardar?')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Seguir editando'))),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: ShellyColors.danger),
              child: Text(tr('Salir')),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _saved,
    onPopInvokedWithResult: (didPop, _) async {
      if (!didPop && await _discard() && context.mounted) Navigator.pop(context);
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(_saved ? widget.name : '${widget.name} *', style: ShellyText.title),
        actions: [TextButton(onPressed: _saving || _saved ? null : _save, child: Text(tr('Guardar')))],
      ),
      body: SafeArea(
        child: TextField(
          controller: _controller,
          expands: true,
          maxLines: null,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.multiline,
          style: ShellyText.data.copyWith(color: ShellyColors.ink),
          decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.all(16)),
        ),
      ),
    ),
  );
}
