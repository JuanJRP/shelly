import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/labeled_field.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../connection/application/use_cases/port_forwards.dart';
import '../../../connection/domain/entities/port_forward_rule.dart';
import '../view_models/port_forwards_view_model.dart';
import '../../../../core/i18n.dart';

/// The host's saved rules; they start every time a session to the host connects.
class PortForwardSection extends ConsumerWidget {
  const PortForwardSection({super.key, required this.hostId});

  final String hostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(portForwardsViewModelProvider(hostId)).value ?? const <PortForwardRule>[];
    final viewModel = ref.read(portForwardsViewModelProvider(hostId).notifier);
    Future<void> edit([PortForwardRule? rule]) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RuleEditor(
        rule: rule,
        save: (draft) => viewModel.save(draft, existing: rule),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        SectionHeader(tr('Port forwarding')),
        for (final rule in rules)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: Text(describeForward(rule), style: ShellyText.data.copyWith(color: ShellyColors.ink)),
            trailing: IconButton(
              tooltip: tr('Borrar'),
              icon: const Icon(Icons.delete_outline, color: ShellyColors.inkMuted),
              onPressed: () => viewModel.delete(rule.id),
            ),
            onTap: () => edit(rule),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(onPressed: edit, icon: const Icon(Icons.add), label: Text(tr('Añadir regla'))),
        ),
      ],
    );
  }
}

class _RuleEditor extends StatefulWidget {
  const _RuleEditor({required this.rule, required this.save});

  final PortForwardRule? rule;
  final Future<Result<PortForwardRule>> Function(PortForwardDraft draft) save;

  @override
  State<_RuleEditor> createState() => _RuleEditorState();
}

class _RuleEditorState extends State<_RuleEditor> {
  late var _type = widget.rule?.type ?? ForwardType.local;
  late final _bindAddress = TextEditingController(text: widget.rule?.bindAddress ?? '127.0.0.1');
  late final _bindPort = TextEditingController(text: widget.rule?.bindPort.value.toString());
  late final _destinationHost = TextEditingController(text: widget.rule?.destinationHost?.value ?? 'localhost');
  late final _destinationPort = TextEditingController(text: widget.rule?.destinationPort?.value.toString());
  ValidationFailure? _error;

  @override
  void dispose() {
    for (final c in [_bindAddress, _bindPort, _destinationHost, _destinationPort]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _errorFor(String field) => _error?.field == field ? _error!.message : null;

  Future<void> _submit() async {
    final result = await widget.save((
      type: _type,
      bindAddress: _bindAddress.text,
      bindPort: _bindPort.text,
      destinationHost: _destinationHost.text,
      destinationPort: _destinationPort.text,
    ));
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
    final (bindLabel, destinationHelper) = switch (_type) {
      ForwardType.local => (tr('Puerto en el móvil'), tr('Visto desde el servidor')),
      ForwardType.remote => (tr('Puerto en el servidor'), tr('Visto desde el móvil')),
      ForwardType.dynamic => (tr('Puerto SOCKS en el móvil'), ''),
    };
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
                widget.rule == null ? tr('Nueva regla') : tr('Editar regla'),
                style: ShellyText.title.copyWith(color: ShellyColors.ink),
              ),
              const SizedBox(height: 16),
              SegmentedButton<ForwardType>(
                segments: [
                  ButtonSegment(value: ForwardType.local, label: Text(tr('Local'))),
                  ButtonSegment(value: ForwardType.remote, label: Text(tr('Remoto'))),
                  ButtonSegment(value: ForwardType.dynamic, label: Text(tr('Dinámico'))),
                ],
                selected: {_type},
                showSelectedIcon: false,
                onSelectionChanged: (selected) => setState(() => _type = selected.single),
              ),
              const SizedBox(height: 16),
              LabeledField(
                label: bindLabel,
                controller: _bindPort,
                hint: _type == ForwardType.dynamic ? '1080' : '8080',
                mono: true,
                keyboardType: TextInputType.number,
                error: _errorFor('bindPort'),
              ),
              LabeledField(
                label: tr('Escuchar en'),
                controller: _bindAddress,
                mono: true,
                keyboardType: TextInputType.url,
                helper: tr('0.0.0.0 para aceptar conexiones de otros equipos'),
              ),
              if (_type != ForwardType.dynamic) ...[
                LabeledField(
                  label: tr('Destino'),
                  controller: _destinationHost,
                  mono: true,
                  keyboardType: TextInputType.url,
                  helper: destinationHelper,
                  error: _errorFor('destinationHost'),
                ),
                LabeledField(
                  label: tr('Puerto de destino'),
                  controller: _destinationPort,
                  hint: '80',
                  mono: true,
                  keyboardType: TextInputType.number,
                  error: _errorFor('destinationPort'),
                ),
              ],
              const SizedBox(height: 8),
              FilledButton(onPressed: _submit, child: Text(tr('Guardar'))),
            ],
          ),
        ),
      ),
    );
  }
}
