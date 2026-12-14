import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../domain/session_log.dart';
import '../view_models/session_logs_view_model.dart';
import '../../../../core/i18n.dart';

class SessionLogsView extends ConsumerWidget {
  const SessionLogsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(sessionLogsViewModelProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Registros de sesiones'), style: ShellyText.title)),
      body: switch (logs) {
        AsyncData(value: final logs) when logs.isEmpty => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              tr('Activa "Registrar sesiones" en Ajustes y la salida de cada sesión se guarda aquí, cifrada.'),
              textAlign: TextAlign.center,
              style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
            ),
          ),
        ),
        AsyncData(value: final logs) => ListView(
          children: [
            for (final log in logs)
              ListTile(
                title: Text(log.title, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                subtitle: Text(
                  '${_date(log.started)} · ${(log.size / 1024).toStringAsFixed(0)} KB',
                  style: ShellyText.data.copyWith(color: ShellyColors.inkMuted),
                ),
                onTap: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _SessionLogView(log: log))),
              ),
          ],
        ),
        AsyncError(:final error) => Center(
          child: Text(
            error is Failure ? error.message : '$error',
            style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

String _date(DateTime time) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)} ${two(time.hour)}:${two(time.minute)}';
}

class _SessionLogView extends ConsumerStatefulWidget {
  const _SessionLogView({required this.log});

  final SessionLogInfo log;

  @override
  ConsumerState<_SessionLogView> createState() => _SessionLogViewState();
}

class _SessionLogViewState extends ConsumerState<_SessionLogView> {
  late final Future<Result<String>> _text = ref.read(sessionLogsViewModelProvider.notifier).text(widget.log.id);

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('¿Borrar este registro?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Cancelar'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: ShellyColors.danger),
            child: Text(tr('Borrar')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(sessionLogsViewModelProvider.notifier).delete(widget.log.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _text,
    builder: (context, snapshot) {
      final text = switch (snapshot.data) {
        Ok(:final value) => value,
        _ => null,
      };
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.log.title, style: ShellyText.title),
          actions: [
            IconButton(
              tooltip: tr('Copiar todo'),
              icon: const Icon(Icons.copy),
              onPressed: text == null
                  ? null
                  : () async {
                      await Clipboard.setData(ClipboardData(text: text));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Registro copiado'))));
                      }
                    },
            ),
            IconButton(tooltip: tr('Borrar'), icon: const Icon(Icons.delete_outline), onPressed: _delete),
          ],
        ),
        body: switch (snapshot.data) {
          Ok(:final value) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(value, style: ShellyText.data.copyWith(color: ShellyColors.ink)),
          ),
          Err(:final failure) => Center(
            child: Text(failure.message, style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger)),
          ),
          null => const Center(child: CircularProgressIndicator()),
        },
      );
    },
  );
}
