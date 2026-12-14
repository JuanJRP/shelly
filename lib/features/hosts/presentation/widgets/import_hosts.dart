import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../security/application/security_providers.dart';
import '../../application/hosts_providers.dart';
import '../../domain/cloud_inventory.dart';
import '../../domain/host_imports.dart';
import '../view_models/hosts_view_model.dart';
import '../../../../core/i18n.dart';

const _lan = 'lan';

Future<void> showImportHosts(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const _ImportDialog());

class _ImportDialog extends ConsumerStatefulWidget {
  const _ImportDialog();

  @override
  ConsumerState<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends ConsumerState<_ImportDialog> {
  final _config = TextEditingController();

  /// A [HostImportFormat], a [CloudProvider] or [_lan].
  Object _source = HostImportFormat.sshConfig;
  final _credentials = <String, TextEditingController>{};
  String? _message;
  bool _busy = false;

  @override
  void dispose() {
    _config.dispose();
    for (final controller in _credentials.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _openFile() async {
    ref.read(appLockProvider.notifier).allowNextExit();
    final text = await ref.read(textFilePickerProvider).pickText();
    if (text != null && mounted) setState(() => _config.text = text);
  }

  Future<void> _import() async {
    setState(() => _busy = true);
    final result = await switch (_source) {
      _lan => ref.read(importFromLanProvider)(),
      final CloudProvider provider => ref.read(importFromCloudProvider)(provider, {
        for (final field in provider.fields) field.key: _credentials[field.key]?.text ?? '',
      }),
      final format => ref.read(importHostsProvider)(format as HostImportFormat, _config.text),
    };
    if (!mounted) return;
    switch (result) {
      case Ok(value: (:final added, :final skipped)):
        ref.invalidate(hostsViewModelProvider);
        final ignored = skipped == 0 ? '' : tr('; {0} ya existían o no eran válidos', [skipped]);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${added == 1 ? tr('1 host importado') : tr('{0} hosts importados', [added])}$ignored'),
          ),
        );
        Navigator.pop(context);
      case Err(:final failure):
        setState(() {
          _busy = false;
          _message = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    return AlertDialog(
      title: Text(tr('Importar hosts')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButton<Object>(
              value: source,
              isExpanded: true,
              items: [
                for (final format in HostImportFormat.values)
                  DropdownMenuItem(
                    value: format,
                    child: Text(format.label, style: ShellyText.body),
                  ),
                DropdownMenuItem(
                  value: _lan,
                  child: Text(tr('Red local'), style: ShellyText.body),
                ),
                for (final provider in CloudProvider.values)
                  DropdownMenuItem(
                    value: provider,
                    child: Text(provider.label, style: ShellyText.body),
                  ),
              ],
              onChanged: (picked) => setState(() {
                _source = picked ?? _source;
                _message = null;
              }),
            ),
            const SizedBox(height: 8),
            if (source == _lan)
              Text(
                tr(
                  'Busca en la red Wi-Fi del móvil (las 254 direcciones de su /24) las máquinas con un servidor SSH '
                  'en el puerto 22 y las importa con su nombre de red. Tarda unos segundos.',
                ),
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
              ),
            if (source is CloudProvider) ...[
              Text(
                tr(
                  'Se importan las máquinas con su nombre y dirección (la pública si la tienen). Las credenciales '
                  'solo se usan para esta consulta y no se guardan.',
                ),
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
              ),
              for (final field in source.fields)
                TextField(
                  controller: _credentials.putIfAbsent(field.key, TextEditingController.new),
                  obscureText: field.secret,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(labelText: tr(field.label)),
                ),
            ] else if (source is HostImportFormat) ...[
              Text(
                tr(
                  'Pega el archivo o ábrelo. Se importan nombre, dirección, puerto y usuario; las claves se '
                  'importan aparte.',
                ),
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _config,
                minLines: 6,
                maxLines: 12,
                autocorrect: false,
                style: ShellyText.terminal.copyWith(color: ShellyColors.ink, fontSize: 12),
                decoration: InputDecoration(hintText: tr(source.hint)),
              ),
              TextButton.icon(
                onPressed: _busy ? null : _openFile,
                icon: const Icon(Icons.folder_open_outlined, size: 18),
                label: Text(tr('Abrir archivo')),
              ),
            ],
            if (_message != null) Text(_message!, style: ShellyText.caption.copyWith(color: ShellyColors.danger)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton(onPressed: _busy ? null : _import, child: Text(tr('Importar'))),
      ],
    );
  }
}
