import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/labeled_field.dart';
import '../../domain/entities/ssh_key.dart';
import '../view_models/keys_view_model.dart';
import '../../../../core/i18n.dart';

Future<void> showGenerateKeySheet(BuildContext context) =>
    showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => const _GenerateKeySheet());

const _typeDetails = {
  KeyType.ed25519: 'Recomendada: corta, rápida y segura',
  KeyType.ecdsa: 'P-256, para servidores que no aceptan Ed25519',
  KeyType.rsa: '4096 bits, para servidores antiguos. Tarda unos segundos',
};

class _GenerateKeySheet extends ConsumerStatefulWidget {
  const _GenerateKeySheet();

  @override
  ConsumerState<_GenerateKeySheet> createState() => _GenerateKeySheetState();
}

class _GenerateKeySheetState extends ConsumerState<_GenerateKeySheet> {
  final _name = TextEditingController();
  KeyType _type = KeyType.ed25519;
  bool _working = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() => _working = true);
    final result = await ref.read(keysViewModelProvider.notifier).generate(_name.text, _type);
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context);
      case Err(:final failure):
        setState(() => _working = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('Generar clave'), style: ShellyText.title.copyWith(color: ShellyColors.ink)),
              const SizedBox(height: 16),
              LabeledField(label: tr('Nombre'), controller: _name, hint: 'id_${_type.name}'),
              for (final type in KeyType.values)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  tileColor: type == _type ? ShellyColors.accentTint : null,
                  title: Text(type.label, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                  subtitle: Text(
                    tr(_typeDetails[type]!),
                    style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
                  ),
                  trailing: type == _type ? const Icon(Icons.check, color: ShellyColors.accent) : null,
                  onTap: _working ? null : () => setState(() => _type = type),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _working ? null : _generate,
                child: _working
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(tr('Generar')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
