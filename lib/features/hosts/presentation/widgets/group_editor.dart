import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/choice_sheet.dart';
import '../../../../shared/presentation/widgets/labeled_field.dart';
import '../../../keys/application/keys_providers.dart';
import '../../../keys/domain/entities/identity.dart';
import '../../application/hosts_providers.dart';
import '../../domain/entities/group.dart';
import '../view_models/hosts_view_model.dart';
import '../../../../core/i18n.dart';

Future<void> showGroupEditor(BuildContext context, WidgetRef ref, Group group) async {
  final identities = switch (await ref.read(identityRepositoryProvider).getAll()) {
    Ok(:final value) => value,
    Err() => const <Identity>[],
  };
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _GroupEditor(group: group, identities: identities),
  );
}

class _GroupEditor extends ConsumerStatefulWidget {
  const _GroupEditor({required this.group, required this.identities});

  final Group group;
  final List<Identity> identities;

  @override
  ConsumerState<_GroupEditor> createState() => _GroupEditorState();
}

class _GroupEditorState extends ConsumerState<_GroupEditor> {
  late final _name = TextEditingController(text: widget.group.name);
  late final _username = TextEditingController(text: widget.group.username);
  late final _startupCommand = TextEditingController(text: widget.group.startupCommand);
  late String? _identityId = widget.group.identityId;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _startupCommand.dispose();
    super.dispose();
  }

  Future<void> _pickIdentity() async {
    final picked = await showChoiceSheet<String?>(
      context,
      title: tr('Identidad del grupo'),
      choices: [
        (value: null, label: tr('Ninguna'), detail: null, selected: _identityId == null),
        for (final identity in widget.identities)
          (value: identity.id, label: identity.name, detail: identity.username, selected: identity.id == _identityId),
      ],
    );
    if (picked != null && mounted) setState(() => _identityId = picked.value);
  }

  Future<void> _save() async {
    final result = await ref.read(saveGroupProvider)(widget.group, (
      name: _name.text,
      username: _username.text,
      identityId: _identityId,
      startupCommand: _startupCommand.text,
    ));
    if (!mounted) return;
    switch (result) {
      case Ok():
        ref.invalidate(hostsViewModelProvider);
        Navigator.pop(context);
      case Err(:final failure):
        setState(() => _error = failure is ValidationFailure ? failure.message : tr('No se pudo guardar'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final identity = widget.identities.where((i) => i.id == _identityId).firstOrNull;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('Grupo'), style: ShellyText.title.copyWith(color: ShellyColors.ink)),
              const SizedBox(height: 4),
              Text(
                tr('Los hosts del grupo usan estos valores cuando no tienen los suyos.'),
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkMuted),
              ),
              const SizedBox(height: 16),
              LabeledField(label: tr('Nombre'), controller: _name, error: _error),
              LabeledField(label: tr('Usuario'), controller: _username, hint: 'root', mono: true),
              PickerField(
                label: tr('Identidad'),
                value: identity == null ? tr('Ninguna') : '${identity.name} (${identity.username})',
                onTap: _pickIdentity,
              ),
              LabeledField(
                label: tr('Comando inicial'),
                controller: _startupCommand,
                hint: 'tmux new -A -s main',
                mono: true,
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: _save, child: Text(tr('Guardar'))),
            ],
          ),
        ),
      ),
    );
  }
}
