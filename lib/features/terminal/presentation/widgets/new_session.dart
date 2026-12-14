import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/choice_sheet.dart';
import '../../application/terminal_settings_providers.dart';
import '../../domain/serial.dart';
import '../../../../core/i18n.dart';

/// Android, Linux and macOS can run a local shell and talk to USB serial adapters.
bool get localSessionsSupported =>
    !kIsWeb && defaultTargetPlatform != TargetPlatform.iOS && defaultTargetPlatform != TargetPlatform.windows;

/// Asks for the adapter and speed; null if there is none or the user backs out.
Future<String?> pickSerialHostId(BuildContext context, WidgetRef ref) async {
  final devices = await ref.read(serialPortsProvider).list();
  if (!context.mounted) return null;
  if (devices.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('No hay adaptadores serial conectados'))));
    return null;
  }
  final device = devices.length == 1
      ? devices.single
      : (await showChoiceSheet<SerialDevice>(
          context,
          title: tr('Adaptador'),
          choices: [for (final d in devices) (value: d, label: d.name, detail: d.id, selected: false)],
        ))?.value;
  if (device == null || !context.mounted) return null;
  final baud = await showChoiceSheet<int>(
    context,
    title: tr('Velocidad'),
    choices: [
      for (final rate in serialBaudRates)
        (value: rate, label: tr('{0} baudios', [rate]), detail: null, selected: rate == 115200),
    ],
  );
  return baud == null ? null : serialHostId(device.id, baud.value);
}

enum NewSessionChoice { sameHost, files, otherHost, localShell, serial }

/// [hostTitle] is null when the session is not to a saved host, so there is nothing to repeat.
/// [folder] is where the shell is, when it reported it; Archivos opens there.
Future<NewSessionChoice?> showNewSessionSheet(BuildContext context, {required String? hostTitle, String? folder}) {
  Widget option(BuildContext context, IconData icon, String label, NewSessionChoice choice, {String? detail}) =>
      ListTile(
        leading: Icon(icon, color: ShellyColors.inkSecondary),
        title: Text(label, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
        subtitle: detail == null
            ? null
            : Text(detail, style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted)),
        onTap: () => Navigator.pop(context, choice),
      );
  return showModalBottomSheet<NewSessionChoice>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(tr('Nueva sesión'), style: ShellyText.title.copyWith(color: ShellyColors.ink)),
          ),
          if (hostTitle != null) ...[
            option(context, Icons.terminal, tr('Otra terminal en {0}', [hostTitle]), NewSessionChoice.sameHost),
            option(
              context,
              Icons.folder_outlined,
              tr('Archivos de {0}', [hostTitle]),
              NewSessionChoice.files,
              detail: folder == null ? null : tr('En {0}', [folder]),
            ),
            const Divider(indent: 20, endIndent: 20),
          ],
          option(context, Icons.dns_outlined, tr('Otro host'), NewSessionChoice.otherHost),
          if (localSessionsSupported) ...[
            option(
              context,
              Icons.smartphone,
              tr('Shell local'),
              NewSessionChoice.localShell,
              detail: tr('Este dispositivo'),
            ),
            option(context, Icons.usb, tr('Serial USB'), NewSessionChoice.serial),
          ],
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
