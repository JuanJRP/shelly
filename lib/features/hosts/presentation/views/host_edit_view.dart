import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/choice_sheet.dart';
import '../../../../shared/presentation/widgets/fields_dialog.dart';
import '../../../../shared/presentation/widgets/segmented_tabs.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../../../shared/presentation/widgets/labeled_field.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../terminal/domain/terminal_settings.dart';
import '../../application/use_cases/save_host.dart';
import '../../domain/entities/host.dart';
import '../../application/use_cases/load_host_form.dart';
import '../view_models/host_edit_view_model.dart';
import '../widgets/port_forward_section.dart';
import '../../../../shared/presentation/widgets/shelly_backdrop.dart';
import '../../../../core/i18n.dart';

const _newEntry = '\u0000new';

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
  final _startupCommand = TextEditingController();
  final _tags = <String>[];
  final _proxy = TextEditingController();
  final _environment = TextEditingController();
  String? _terminalTheme;
  String? _terminalFont;
  String? _encoding;
  String? _jumpHostId;
  bool _agentForwarding = false;
  bool _mosh = false;
  bool _telnet = false;
  String? _groupId;
  String? _identityId;
  ValidationFailure? _error;
  bool _filled = false;
  bool _saving = false;

  HostEditViewModel get _viewModel => ref.read(hostEditViewModelProvider(widget.hostId).notifier);

  @override
  void dispose() {
    for (final c in [_alias, _address, _port, _username, _startupCommand, _proxy, _environment]) {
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
      _startupCommand.text = host.startupCommand ?? '';
      _tags.addAll(host.tags);
      _proxy.text = host.proxy ?? '';
      _jumpHostId = host.jumpHostId;
      _agentForwarding = host.agentForwarding;
      _mosh = host.mosh;
      _telnet = host.protocol == Protocol.telnet;
      _terminalTheme = host.terminalTheme;
      _terminalFont = host.terminalFont;
      _encoding = host.encoding;
      _environment.text = formatEnvironment(host.environment);
      _groupId = host.groupId;
      _identityId = host.identityId;
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await _viewModel.save((
      alias: _alias.text,
      address: _address.text,
      port: _port.text,
      username: _username.text,
      groupId: _groupId,
      identityId: _identityId,
      startupCommand: _startupCommand.text,
      tags: _tags.join(', '),
      jumpHostId: _jumpHostId,
      proxy: _proxy.text,
      agentForwarding: _agentForwarding,
      mosh: _mosh,
      telnet: _telnet,
      terminalTheme: _terminalTheme,
      terminalFont: _terminalFont,
      encoding: _encoding,
      environment: _environment.text,
    ));
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        Navigator.pop(context);
      case Err(failure: final ValidationFailure failure):
        setState(() => _error = failure);
      case Err(:final failure):
        _snack(tr('No se pudo guardar: {0}', [failure.message]));
    }
  }

  String get _protocolHint => _telnet
      ? tr('Sin cifrar: solo para equipos antiguos o de red que no tienen SSH')
      : _mosh
      ? tr('Aguanta cambios de red y suspensiones; necesita mosh-server en el servidor')
      : tr('Conexión cifrada estándar');

  void _setProtocol(Protocol protocol) => setState(() {
    final wasTelnet = _telnet;
    _telnet = protocol == Protocol.telnet;
    _mosh = protocol == Protocol.mosh;
    // Follow the protocol's usual port while the user has not chosen another.
    final port = _port.text.trim();
    if (_telnet && !wasTelnet && (port.isEmpty || port == '22')) _port.text = '23';
    if (!_telnet && wasTelnet && port == '23') _port.text = '22';
  });

  Future<void> _addTag() async {
    final values = await showFieldsDialog(
      context,
      title: tr('Nueva etiqueta'),
      fields: [tr('Etiqueta')],
      confirm: tr('Añadir'),
    );
    final tag = values?[tr('Etiqueta')]?.trim() ?? '';
    if (!mounted || tag.isEmpty || _tags.contains(tag)) return;
    setState(() => _tags.add(tag));
  }

  void _snack(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  String? _errorFor(String field) => _error?.field == field ? _error!.message : null;

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(hostEditViewModelProvider(widget.hostId));
    if (form case AsyncData(:final value)) _fill(value);
    return Scaffold(
      body: ShellyBackdrop(
        child: SafeArea(
          child: switch (form) {
            AsyncData(:final value) => _buildForm(value),
            AsyncError(:final error) => Center(
              child: Text(
                error is Failure ? error.message : tr('No se pudo abrir el host'),
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger),
              ),
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }

  Widget _buildForm(HostForm form) {
    final identity = form.identities.where((i) => i.id == _identityId).firstOrNull;
    final group = form.groups.where((g) => g.id == _groupId).firstOrNull;
    return Column(
      children: [
        FormHeader(
          title: form.host == null ? tr('Nuevo host') : tr('Editar host'),
          actionLabel: tr('Guardar'),
          onAction: _saving ? null : _save,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              LabeledField(label: tr('Alias'), controller: _alias, hint: tr('Opcional, por defecto la dirección')),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: LabeledField(
                      label: tr('Dirección'),
                      controller: _address,
                      hint: '192.168.1.20',
                      mono: true,
                      keyboardType: TextInputType.url,
                      error: _errorFor('address'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 88,
                    child: LabeledField(
                      label: tr('Puerto'),
                      controller: _port,
                      mono: true,
                      keyboardType: TextInputType.number,
                      error: _errorFor('port'),
                    ),
                  ),
                ],
              ),
              LabeledField(
                label: tr('Usuario'),
                controller: _username,
                hint: identity?.username ?? 'root',
                mono: true,
                helper: identity == null ? null : tr('Vacío para usar el de la identidad'),
              ),
              Text(tr('Protocolo'), style: ShellyText.caption.copyWith(color: ShellyColors.inkSecondary)),
              const SizedBox(height: 6),
              SegmentedTabs<Protocol>(
                segments: const [(Protocol.ssh, 'SSH'), (Protocol.mosh, 'Mosh'), (Protocol.telnet, 'Telnet')],
                selected: _telnet ? Protocol.telnet : (_mosh ? Protocol.mosh : Protocol.ssh),
                onChanged: _setProtocol,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                child: Text(
                  _errorFor('mosh') ?? _errorFor('telnet') ?? _protocolHint,
                  style: ShellyText.caption.copyWith(
                    color: (_errorFor('mosh') ?? _errorFor('telnet')) == null
                        ? ShellyColors.inkMuted
                        : ShellyColors.danger,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ShellyCard(
                children: [
                  _CardRow(
                    label: tr('Identidad'),
                    value: identity == null ? tr('Ninguna') : identity.name,
                    onTap: () => _pickIdentity(form),
                  ),
                  _CardRow(label: tr('Grupo'), value: group?.name ?? tr('Sin grupo'), onTap: () => _pickGroup(form)),
                  _CardRow(
                    label: tr('Jump host'),
                    value: form.jumpHosts.where((h) => h.id == _jumpHostId).firstOrNull?.alias ?? tr('Directo'),
                    onTap: () => _pickJumpHost(form),
                  ),
                ],
              ),
              if (_errorFor('jump') case final error?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                  child: Text(error, style: ShellyText.caption.copyWith(color: ShellyColors.danger)),
                ),
              const SizedBox(height: 16),
              Text(tr('Etiquetas'), style: ShellyText.caption.copyWith(color: ShellyColors.inkSecondary)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in _tags)
                    InputChip(
                      label: Text(tag),
                      onDeleted: () => setState(() => _tags.remove(tag)),
                      deleteIcon: const Icon(Icons.close, size: 14),
                      backgroundColor: ShellyColors.surfaceKey,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      labelStyle: ShellyText.bodySmall.copyWith(fontSize: 13, color: ShellyColors.ink),
                    ),
                  ActionChip(
                    label: Text(tr('+ Añadir')),
                    onPressed: _addTag,
                    backgroundColor: Colors.transparent,
                    side: const BorderSide(color: Color(0xFF3A404A)),
                    shape: const StadiumBorder(),
                    labelStyle: ShellyText.bodySmall.copyWith(fontSize: 13, color: ShellyColors.inkMuted),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SectionHeader(tr('Avanzado')),
              LabeledField(
                label: tr('Comando inicial'),
                controller: _startupCommand,
                hint: group?.startupCommand ?? 'tmux new -A -s main',
                mono: true,
                helper: tr('Se escribe al conectar'),
              ),
              LabeledField(
                label: tr('Proxy'),
                controller: _proxy,
                hint: 'socks5://127.0.0.1:1080',
                mono: true,
                keyboardType: TextInputType.url,
                helper: tr('Opcional; SOCKS5 o HTTP'),
                error: _errorFor('proxy'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _agentForwarding,
                onChanged: (on) => setState(() => _agentForwarding = on),
                title: Text(tr('Agent forwarding'), style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                subtitle: Text(
                  tr('El servidor puede usar las claves del agente SSH, como ssh -A'),
                  style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
                ),
              ),
              const SizedBox(height: 8),
              SectionHeader(tr('Terminal')),
              PickerField(
                label: tr('Tema'),
                value: TerminalThemeId.values.asNameMap()[_terminalTheme]?.label ?? tr('El de Ajustes'),
                onTap: () => _pickOption(tr('Tema'), _terminalTheme, {
                  for (final theme in TerminalThemeId.values) theme.name: theme.label,
                }, (value) => _terminalTheme = value),
              ),
              PickerField(
                label: tr('Fuente'),
                value: TerminalFont.values.asNameMap()[_terminalFont]?.label ?? tr('La de Ajustes'),
                onTap: () => _pickOption(
                  tr('Fuente'),
                  _terminalFont,
                  {for (final font in TerminalFont.values) font.name: font.label},
                  (value) => _terminalFont = value,
                  defaultLabel: tr('La de Ajustes'),
                ),
              ),
              PickerField(
                label: tr('Codificación'),
                value: _encoding == 'latin1' ? 'ISO-8859-1' : 'UTF-8',
                onTap: () => _pickOption(tr('Codificación'), _encoding, {'latin1': 'ISO-8859-1'}, (value) {
                  _encoding = value;
                }, defaultLabel: 'UTF-8'),
              ),
              LabeledField(
                label: tr('Variables de entorno'),
                controller: _environment,
                hint: 'LANG=es_ES.UTF-8',
                mono: true,
                maxLines: 3,
                helper: tr('Una por línea; el servidor solo acepta las de su AcceptEnv'),
                error: _errorFor('environment'),
              ),
              if (form.host case final host?) PortForwardSection(hostId: host.id),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickIdentity(HostForm form) async {
    final picked = await showChoiceSheet<String?>(
      context,
      title: tr('Identidad'),
      choices: [
        (value: null, label: tr('Ninguna'), detail: tr('Se usa la contraseña'), selected: _identityId == null),
        for (final identity in form.identities)
          (value: identity.id, label: identity.name, detail: identity.username, selected: identity.id == _identityId),
      ],
      actionLabel: tr('Nueva identidad'),
      actionValue: _newEntry,
    );
    if (!mounted || picked == null) return;
    if (picked.value != _newEntry) return setState(() => _identityId = picked.value);
    await context.push('/keys/identities/new');
    ref.invalidate(hostEditViewModelProvider(widget.hostId));
  }

  Future<void> _pickJumpHost(HostForm form) async {
    final picked = await showChoiceSheet<String?>(
      context,
      title: tr('Saltar por'),
      choices: [
        (value: null, label: tr('Conexión directa'), detail: null, selected: _jumpHostId == null),
        for (final host in form.jumpHosts)
          (value: host.id, label: host.alias, detail: hostTarget(host), selected: host.id == _jumpHostId),
      ],
    );
    if (mounted && picked != null) setState(() => _jumpHostId = picked.value);
  }

  /// [options] maps stored values to labels; null keeps the default.
  Future<void> _pickOption(
    String title,
    String? current,
    Map<String, String> options,
    void Function(String? value) apply, {
    String? defaultLabel,
  }) async {
    defaultLabel ??= tr('El de Ajustes');
    final picked = await showChoiceSheet<String?>(
      context,
      title: title,
      choices: [
        (value: null, label: defaultLabel, detail: null, selected: current == null),
        for (final MapEntry(:key, :value) in options.entries)
          (value: key, label: value, detail: null, selected: key == current),
      ],
    );
    if (mounted && picked != null) setState(() => apply(picked.value));
  }

  Future<void> _pickGroup(HostForm form) async {
    final picked = await showChoiceSheet<String?>(
      context,
      title: tr('Grupo'),
      choices: [
        (value: null, label: tr('Sin grupo'), detail: null, selected: _groupId == null),
        for (final group in form.groups)
          (value: group.id, label: group.name, detail: null, selected: group.id == _groupId),
      ],
      actionLabel: tr('Nuevo grupo'),
      actionValue: _newEntry,
    );
    if (!mounted || picked == null) return;
    if (picked.value != _newEntry) return setState(() => _groupId = picked.value);

    final name = await showDialog<String>(context: context, builder: (_) => const _GroupNameDialog());
    if (!mounted || name == null) return;
    switch (await _viewModel.createGroup(name)) {
      case Ok(value: final group):
        setState(() => _groupId = group.id);
      case Err(:final failure):
        _snack(failure.message);
    }
  }
}

class _CardRow extends StatelessWidget {
  const _CardRow({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: ShellyText.bodySmall.copyWith(color: ShellyColors.ink)),
              ),
              Flexible(
                child: Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: ShellyText.bodySmall.copyWith(fontSize: 13, color: ShellyColors.inkMuted),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.chevron_right, size: 16, color: Color(0xFF6B727D)),
            ],
          ),
        ),
      ),
    );
  }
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
      title: Text(tr('Nuevo grupo')),
      content: TextField(
        controller: _name,
        autofocus: true,
        decoration: InputDecoration(hintText: tr('Trabajo')),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: ShellyColors.inkSecondary),
          child: Text(tr('Cancelar')),
        ),
        TextButton(onPressed: () => Navigator.pop(context, _name.text), child: Text(tr('Crear'))),
      ],
    );
  }
}
