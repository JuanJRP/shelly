import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/choice_sheet.dart';
import '../../../../shared/presentation/widgets/labeled_field.dart';
import '../../application/use_cases/key_use_cases.dart';
import '../../domain/entities/identity.dart';
import '../view_models/keys_view_model.dart';
import '../../../../shared/presentation/widgets/shelly_backdrop.dart';
import '../../../../core/i18n.dart';

class IdentityEditView extends ConsumerStatefulWidget {
  const IdentityEditView({super.key, this.identityId});

  final String? identityId;

  @override
  ConsumerState<IdentityEditView> createState() => _IdentityEditViewState();
}

class _IdentityEditViewState extends ConsumerState<IdentityEditView> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  String? _keyId;
  Identity? _existing;
  ValidationFailure? _error;
  bool _filled = false;

  @override
  void dispose() {
    for (final c in [_name, _username, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(KeysOverview overview) {
    if (_filled) return;
    _filled = true;
    _existing = overview.identities.where((i) => i.id == widget.identityId).firstOrNull;
    if (_existing case final identity?) {
      _name.text = identity.name;
      _username.text = identity.username;
      _password.text = identity.password ?? '';
      _keyId = identity.keyId;
    }
  }

  Future<void> _save() async {
    final result = await ref.read(keysViewModelProvider.notifier).saveIdentity((
      name: _name.text,
      username: _username.text,
      keyId: _keyId,
      password: _password.text,
    ), existing: _existing);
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

  Future<void> _delete() async {
    final result = await ref.read(keysViewModelProvider.notifier).deleteIdentity(_existing!.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context);
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _pickKey(KeysOverview overview) async {
    final picked = await showChoiceSheet<String?>(
      context,
      title: tr('Clave'),
      choices: [
        (value: null, label: tr('Sin clave'), detail: tr('Solo contraseña'), selected: _keyId == null),
        for (final key in overview.keys)
          (
            value: key.id,
            label: key.name,
            detail: '${key.type.label} · ${key.fingerprint}',
            selected: key.id == _keyId,
          ),
      ],
    );
    if (picked != null) setState(() => _keyId = picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(keysViewModelProvider);
    if (overview case AsyncData(:final value)) _fill(value);
    return Scaffold(
      body: ShellyBackdrop(
        child: SafeArea(
          child: switch (overview) {
            AsyncData(:final value) => Column(
              children: [
                FormHeader(
                  title: _existing == null ? tr('Nueva identidad') : tr('Editar identidad'),
                  actionLabel: tr('Guardar'),
                  onAction: _save,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      LabeledField(
                        label: tr('Nombre'),
                        controller: _name,
                        hint: tr('Opcional, por defecto el usuario'),
                      ),
                      LabeledField(
                        label: tr('Usuario'),
                        controller: _username,
                        hint: 'deploy',
                        mono: true,
                        error: _error?.field == 'username' ? _error!.message : null,
                      ),
                      PickerField(
                        label: tr('Clave'),
                        value: value.keys.where((k) => k.id == _keyId).firstOrNull?.name ?? tr('Sin clave'),
                        onTap: () => _pickKey(value),
                      ),
                      LabeledField(
                        label: tr('Contraseña'),
                        controller: _password,
                        obscure: true,
                        hint: tr('Opcional'),
                        helper: tr('Si la dejas vacía, se pide al conectar. Si la guardas, va en el vault cifrado.'),
                      ),
                      if (_existing != null) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _delete,
                          style: TextButton.styleFrom(foregroundColor: ShellyColors.danger),
                          child: Text(tr('Eliminar identidad')),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            AsyncError(:final error) => Center(
              child: Text(
                error is Failure ? error.message : tr('No se pudo abrir la identidad'),
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger),
              ),
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}
