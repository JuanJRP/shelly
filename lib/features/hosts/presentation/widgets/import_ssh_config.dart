import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../security/application/security_providers.dart';
import '../../application/hosts_providers.dart';
import '../view_models/hosts_view_model.dart';

Future<void> showImportSshConfig(BuildContext context, WidgetRef ref) =>
    showDialog<void>(context: context, builder: (_) => const _ImportDialog());

class _ImportDialog extends ConsumerStatefulWidget {
  const _ImportDialog();

  @override
  ConsumerState<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends ConsumerState<_ImportDialog> {
  final _config = TextEditingController();
  String? _message;
  bool _busy = false;

  @override
  void dispose() {
    _config.dispose();
    super.dispose();
  }

  Future<void> _openFile() async {
    ref.read(appLockProvider.notifier).allowNextExit();
    final text = await ref.read(textFilePickerProvider).pickText();
    if (text != null && mounted) setState(() => _config.text = text);
  }

  Future<void> _import() async {
    setState(() => _busy = true);
    final result = await ref.read(importSshConfigProvider)(_config.text);
    if (!mounted) return;
    switch (result) {
      case Ok(value: (:final added, :final skipped)):
        ref.invalidate(hostsViewModelProvider);
        final ignored = skipped == 0 ? '' : '; $skipped ya existían o no eran válidos';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${added == 1 ? '1 host importado' : '$added hosts importados'}$ignored')),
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
    return AlertDialog(
      title: const Text('Importar ~/.ssh/config'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pega el archivo o ábrelo. Se importan alias, HostName, User y Port; las claves se importan aparte.',
              style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _config,
              minLines: 6,
              maxLines: 12,
              autocorrect: false,
              style: ShellyText.terminal.copyWith(color: ShellyColors.ink, fontSize: 12),
              decoration: const InputDecoration(hintText: 'Host nas\n  HostName nas.lan\n  User admin\n  Port 2222'),
            ),
            TextButton.icon(
              onPressed: _busy ? null : _openFile,
              icon: const Icon(Icons.folder_open_outlined, size: 18),
              label: const Text('Abrir archivo'),
            ),
            if (_message != null) Text(_message!, style: ShellyText.caption.copyWith(color: ShellyColors.danger)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _busy ? null : _import, child: const Text('Importar')),
      ],
    );
  }
}
