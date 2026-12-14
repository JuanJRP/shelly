import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/updates/application/updates_providers.dart';
import '../../../features/updates/domain/updates.dart';
import '../theme/shelly_colors.dart';
import '../theme/shelly_text.dart';
import '../../../core/i18n.dart';

Future<void> showUpdateDialog(BuildContext context, AppRelease release) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _UpdateDialog(release: release),
);

class _UpdateDialog extends ConsumerStatefulWidget {
  const _UpdateDialog({required this.release});

  final AppRelease release;

  @override
  ConsumerState<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends ConsumerState<_UpdateDialog> {
  var _working = false;
  double? _progress;
  String? _error;

  Future<void> _update() async {
    setState(() {
      _working = true;
      _progress = null;
      _error = null;
    });
    try {
      final opened = await ref
          .read(updateInstallerProvider)
          .install(
            widget.release,
            onProgress: (progress) {
              if (mounted) setState(() => _progress = progress);
            },
          );
      if (!mounted) return;
      if (opened) return Navigator.pop(context);
      setState(() {
        _working = false;
        _error = tr('Permite instalar apps de Shelly en los ajustes que se abrieron y vuelve a tocar Actualizar.');
      });
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _working = false;
          _error = tr('No se pudo descargar: {0}', [e]);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    return AlertDialog(
      title: Text(tr('Hay una nueva versión')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Shelly {0} está disponible.', [widget.release.version]),
            style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
          ),
          if (_working) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                color: ShellyColors.accent,
                backgroundColor: const Color(0xFF2E333B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              progress == null ? tr('Descargando…') : tr('Descargando… {0} %', [(progress * 100).round()]),
              style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
            ),
          ],
          if (_error case final error?) ...[
            const SizedBox(height: 12),
            Text(error, style: ShellyText.caption.copyWith(color: ShellyColors.danger)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: _working ? null : () => Navigator.pop(context), child: Text(tr('Más tarde'))),
        FilledButton(
          onPressed: _working ? null : _update,
          child: Text(_error == null ? tr('Actualizar') : tr('Reintentar')),
        ),
      ],
    );
  }
}
