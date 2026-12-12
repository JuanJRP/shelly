import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../application/use_cases/load_host_form.dart';
import '../../domain/entities/group.dart';
import '../view_models/host_edit_view_model.dart';

class HostEditView extends ConsumerStatefulWidget {
  const HostEditView({super.key, this.hostId});

  final String? hostId;

  @override
  ConsumerState<HostEditView> createState() => _HostEditViewState();
}

class _HostEditViewState extends ConsumerState<HostEditView> {
  final _alias = TextEditingController();
  final _address = TextEditingController();
  final _port = TextEditingController(text: '22');
  final _username = TextEditingController();
  String? _groupId;
  ValidationFailure? _error;
  bool _filled = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_alias, _address, _port, _username]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(HostForm form) {
    if (_filled) return;
    _filled = true;
    if (form.host case final host?) {
      _alias.text = host.alias;
      _address.text = host.address.value;
      _port.text = '${host.port.value}';
      _username.text = host.username ?? '';
      _groupId = host.groupId;
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await ref.read(hostEditViewModelProvider(widget.hostId).notifier).save((
      alias: _alias.text,
      address: _address.text,
      port: _port.text,
      username: _username.text,
      groupId: _groupId,
    ));
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        Navigator.pop(context);
      case Err(failure: final ValidationFailure failure):
        setState(() => _error = failure);
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo guardar: ${failure.message}')));
    }
  }

  String? _errorFor(String field) => _error?.field == field ? _error!.message : null;

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(hostEditViewModelProvider(widget.hostId));
    if (form case AsyncData(:final value)) _fill(value);
    return Scaffold(
      body: SafeArea(
        child: switch (form) {
          AsyncData(value: final form) => _buildForm(form),
          AsyncError(:final error) => Center(
            child: Text(
              error is Failure ? error.message : 'No se pudo abrir el host',
              style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger),
            ),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _buildForm(HostForm form) {
    final groupName = form.groups.where((g) => g.id == _groupId).firstOrNull?.name ?? 'Sin grupo';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Row(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(foregroundColor: ShellyColors.inkSecondary),
                child: const Text('Cancelar'),
              ),
              Expanded(
                child: Text(
                  form.host == null ? 'Nuevo host' : 'Editar host',
                  textAlign: TextAlign.center,
                  style: ShellyText.title.copyWith(color: ShellyColors.ink),
                ),
              ),
              TextButton(onPressed: _saving ? null : _save, child: const Text('Guardar')),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _Field(label: 'Alias', controller: _alias, hint: 'Opcional, por defecto la dirección'),
              _Field(
                label: 'Dirección',
                controller: _address,
                hint: '192.168.1.20 o servidor.ejemplo.com',
                mono: true,
                keyboardType: TextInputType.url,
                error: _errorFor('address'),
              ),
              _Field(
                label: 'Puerto',
                controller: _port,
                mono: true,
                keyboardType: TextInputType.number,
                error: _errorFor('port'),
              ),
              _Field(label: 'Usuario', controller: _username, hint: 'root', mono: true),
              const SizedBox(height: 4),
              Text('Grupo', style: ShellyText.caption.copyWith(color: ShellyColors.inkSecondary)),
              const SizedBox(height: 6),
              Material(
                color: ShellyColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: ShellyColors.border),
                ),
                child: ListTile(
                  title: Text(groupName, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                  trailing: const Icon(Icons.chevron_right, color: ShellyColors.inkMuted),
                  onTap: () => _pickGroup(form.groups),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickGroup(List<Group> groups) async {
    final picked = await showModalBottomSheet<_GroupChoice>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final (choice, name, selected) in [
              (const _NoGroup(), 'Sin grupo', _groupId == null),
              for (final g in groups) (_ExistingGroup(g.id), g.name, g.id == _groupId),
            ])
              ListTile(
                title: Text(name, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                trailing: selected ? const Icon(Icons.check, color: ShellyColors.accent) : null,
                onTap: () => Navigator.pop(context, choice),
              ),
            ListTile(
              leading: const Icon(Icons.add, color: ShellyColors.accent),
              title: Text('Nuevo grupo', style: ShellyText.body.copyWith(color: ShellyColors.accent)),
              onTap: () => Navigator.pop(context, const _NewGroup()),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (picked) {
      case null:
        return;
      case _NoGroup():
        return setState(() => _groupId = null);
      case _ExistingGroup(:final id):
        return setState(() => _groupId = id);
      case _NewGroup():
        break;
    }

    final name = await _askGroupName();
    if (!mounted || name == null) return;
    final result = await ref.read(hostEditViewModelProvider(widget.hostId).notifier).createGroup(name);
    if (!mounted) return;
    switch (result) {
      case Ok(value: final group):
        setState(() => _groupId = group.id);
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<String?> _askGroupName() => showDialog<String>(context: context, builder: (_) => const _GroupNameDialog());
}

class _GroupNameDialog extends StatefulWidget {
  const _GroupNameDialog();

  @override
  State<_GroupNameDialog> createState() => _GroupNameDialogState();
}

class _GroupNameDialogState extends State<_GroupNameDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuevo grupo'),
      content: TextField(
        controller: _name,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Trabajo'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: ShellyColors.inkSecondary),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: () => Navigator.pop(context, _name.text), child: const Text('Crear')),
      ],
    );
  }
}

sealed class _GroupChoice {
  const _GroupChoice();
}

final class _NoGroup extends _GroupChoice {
  const _NoGroup();
}

final class _ExistingGroup extends _GroupChoice {
  const _ExistingGroup(this.id);

  final String id;
}

final class _NewGroup extends _GroupChoice {
  const _NewGroup();
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.hint,
    this.mono = false,
    this.keyboardType,
    this.error,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool mono;
  final TextInputType? keyboardType;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ShellyText.caption.copyWith(color: ShellyColors.inkSecondary)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            autocorrect: false,
            enableSuggestions: false,
            style: (mono ? ShellyText.terminal.copyWith(fontSize: 15) : ShellyText.body).copyWith(
              color: ShellyColors.ink,
            ),
            decoration: InputDecoration(hintText: hint, errorText: error),
          ),
        ],
      ),
    );
  }
}
