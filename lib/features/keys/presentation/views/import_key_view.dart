import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/widgets/labeled_field.dart';
import '../view_models/keys_view_model.dart';
import '../../../../shared/presentation/widgets/shelly_backdrop.dart';
import '../../../../core/i18n.dart';

class ImportKeyView extends ConsumerStatefulWidget {
  const ImportKeyView({super.key});

  @override
  ConsumerState<ImportKeyView> createState() => _ImportKeyViewState();
}

class _ImportKeyViewState extends ConsumerState<ImportKeyView> {
  final _name = TextEditingController();
  final _pem = TextEditingController();
  final _passphrase = TextEditingController();
  ValidationFailure? _error;
  bool _working = false;

  @override
  void dispose() {
    for (final c in [_name, _pem, _passphrase]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text case final text?) _pem.text = text;
  }

  Future<void> _import() async {
    setState(() => _working = true);
    final result = await ref.read(keysViewModelProvider.notifier).import(_name.text, _pem.text, _passphrase.text);
    if (!mounted) return;
    setState(() => _working = false);
    switch (result) {
      case Ok():
        Navigator.pop(context);
      case Err(failure: final ValidationFailure failure):
        setState(() => _error = failure);
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  String? _errorFor(String field) => _error?.field == field ? _error!.message : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ShellyBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              FormHeader(title: tr('Importar clave'), actionLabel: tr('Importar'), onAction: _working ? null : _import),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    LabeledField(label: tr('Nombre'), controller: _name, hint: 'personal', error: _errorFor('name')),
                    LabeledField(
                      label: tr('Clave privada'),
                      controller: _pem,
                      hint: '-----BEGIN OPENSSH PRIVATE KEY-----',
                      mono: true,
                      maxLines: 8,
                      error: _errorFor('key'),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _paste,
                        icon: const Icon(Icons.content_paste, size: 18),
                        label: Text(tr('Pegar del portapapeles')),
                      ),
                    ),
                    const SizedBox(height: 8),
                    LabeledField(
                      label: tr('Passphrase'),
                      controller: _passphrase,
                      obscure: true,
                      hint: tr('Solo si la clave tiene'),
                      error: _errorFor('passphrase'),
                      helper: tr(
                        'Se usa una vez para leer la clave. Shelly la guarda en su vault cifrado sin passphrase.',
                      ),
                    ),
                    if (_working) const LinearProgressIndicator(color: ShellyColors.accent),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
