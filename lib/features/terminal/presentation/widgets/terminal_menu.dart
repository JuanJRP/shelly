import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../application/open_sessions.dart';
import '../../application/terminal_settings_providers.dart';

sealed class TerminalMenuAction {
  const TerminalMenuAction();
}

final class SwitchSession extends TerminalMenuAction {
  const SwitchSession(this.id);

  final String id;
}

final class RunSnippet extends TerminalMenuAction {
  const RunSnippet();
}

final class SearchOutput extends TerminalMenuAction {
  const SearchOutput();
}

final class NewSession extends TerminalMenuAction {
  const NewSession();
}

final class DuplicateSession extends TerminalMenuAction {
  const DuplicateSession();
}

final class ToggleSplit extends TerminalMenuAction {
  const ToggleSplit();
}

final class Disconnect extends TerminalMenuAction {
  const Disconnect();
}

/// [split] is null where the screen is too narrow for two sessions side by side.
Future<TerminalMenuAction?> showTerminalMenu(
  BuildContext context, {
  required String currentSessionId,
  required bool? split,
}) => showModalBottomSheet<TerminalMenuAction>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _TerminalMenu(currentSessionId: currentSessionId, split: split),
);

class _TerminalMenu extends ConsumerWidget {
  const _TerminalMenu({required this.currentSessionId, required this.split});

  final String currentSessionId;
  final bool? split;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(openSessionsProvider);
    final fontSize = ref.watch(terminalSettingsProvider.select((s) => s.fontSize));
    final settings = ref.read(terminalSettingsProvider.notifier);

    Widget item(IconData icon, String label, TerminalMenuAction action, {Color color = ShellyColors.ink}) => ListTile(
      leading: Icon(icon, color: color == ShellyColors.ink ? ShellyColors.inkSecondary : color),
      title: Text(label, style: ShellyText.body.copyWith(color: color)),
      onTap: () => Navigator.pop(context, action),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Text(
                'SESIONES',
                style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted, letterSpacing: 0.8),
              ),
            ),
            for (final session in sessions)
              ListTile(
                leading: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: ShellyColors.success, shape: BoxShape.circle),
                ),
                title: Text(
                  session.title.isEmpty ? 'Conectando…' : session.title,
                  style: ShellyText.body.copyWith(
                    color: session.id == currentSessionId ? ShellyColors.accentLight : ShellyColors.ink,
                  ),
                ),
                trailing: session.id == currentSessionId ? const Icon(Icons.check, color: ShellyColors.accent) : null,
                onTap: () => Navigator.pop(context, session.id == currentSessionId ? null : SwitchSession(session.id)),
              ),
            const Divider(color: ShellyColors.divider),
            item(Icons.bolt_outlined, 'Snippets', const RunSnippet()),
            item(Icons.search, 'Buscar en la salida', const SearchOutput()),
            item(Icons.add, 'Nueva sesión', const NewSession()),
            item(Icons.copy_all_outlined, 'Duplicar sesión', const DuplicateSession()),
            if (split case final split?)
              item(
                split ? Icons.crop_square : Icons.vertical_split_outlined,
                split ? 'Quitar división' : 'Dividir pantalla',
                const ToggleSplit(),
              ),
            ListTile(
              leading: const Icon(Icons.format_size, color: ShellyColors.inkSecondary),
              title: Text('Tamaño de texto', style: ShellyText.body.copyWith(color: ShellyColors.ink)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Reducir',
                    onPressed: fontSize > TerminalSettingsController.minFontSize
                        ? () => settings.change(fontSize: fontSize - 0.5)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      fontSize.toStringAsFixed(fontSize % 1 == 0 ? 0 : 1),
                      textAlign: TextAlign.center,
                      style: ShellyText.body.copyWith(color: ShellyColors.ink),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Aumentar',
                    onPressed: fontSize < TerminalSettingsController.maxFontSize
                        ? () => settings.change(fontSize: fontSize + 0.5)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
            const Divider(color: ShellyColors.divider),
            item(Icons.link_off, 'Desconectar', const Disconnect(), color: ShellyColors.danger),
          ],
        ),
      ),
    );
  }
}
