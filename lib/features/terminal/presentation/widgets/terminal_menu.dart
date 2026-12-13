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
}) => showGeneralDialog<TerminalMenuAction>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Cerrar menú',
  barrierColor: const Color(0x66050608),
  transitionDuration: const Duration(milliseconds: 120),
  pageBuilder: (_, _, _) => SafeArea(
    child: Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.only(top: 52, right: 10),
        child: _TerminalMenu(currentSessionId: currentSessionId, split: split),
      ),
    ),
  ),
  transitionBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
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

    Widget row({required Widget child, required VoidCallback onTap, bool selected = false}) => Material(
      color: selected ? ShellyColors.accent.withValues(alpha: 0.12) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: child),
        ),
      ),
    );
    Widget item(IconData icon, String label, TerminalMenuAction action, {Color color = ShellyColors.ink}) => row(
      onTap: () => Navigator.pop(context, action),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: ShellyText.bodySmall.copyWith(color: color)),
          ),
        ],
      ),
    );
    const divider = Padding(
      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Divider(height: 1, thickness: 1, color: Color(0xFF2E333B)),
    );
    Widget stepper(String label, String tooltip, VoidCallback? onPressed) => SizedBox(
      width: 36,
      height: 34,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        icon: Text(label, style: ShellyText.body.copyWith(fontSize: 18, color: ShellyColors.ink)),
      ),
    );

    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: 264,
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height - 120),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF363C46)),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF23272F), Color(0xFF1A1D23)],
          ),
          boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 48, offset: Offset(0, 24))],
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                child: Text(
                  'SESIONES',
                  style: ShellyText.overline.copyWith(fontSize: 11, color: ShellyColors.inkMuted),
                ),
              ),
              for (final session in sessions)
                row(
                  selected: session.id == currentSessionId,
                  onTap: () =>
                      Navigator.pop(context, session.id == currentSessionId ? null : SwitchSession(session.id)),
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(color: ShellyColors.success, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          session.title.isEmpty ? 'Conectando…' : session.title,
                          overflow: TextOverflow.ellipsis,
                          style: ShellyText.bodySmall.copyWith(color: ShellyColors.ink),
                        ),
                      ),
                      if (session.id == currentSessionId) const Icon(Icons.check, size: 16, color: ShellyColors.accent),
                    ],
                  ),
                ),
              divider,
              item(Icons.add, 'Nueva sesión', const NewSession()),
              item(Icons.copy_all_outlined, 'Duplicar sesión', const DuplicateSession()),
              item(Icons.search, 'Buscar en la salida', const SearchOutput()),
              if (split case final split?)
                item(
                  split ? Icons.crop_square : Icons.vertical_split_outlined,
                  split ? 'Quitar división' : 'Dividir pantalla',
                  const ToggleSplit(),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Tamaño de texto', style: ShellyText.bodySmall.copyWith(color: ShellyColors.ink)),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF14171B),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF2E333B)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          stepper(
                            '−',
                            'Reducir',
                            fontSize > TerminalSettingsController.minFontSize
                                ? () => settings.change(fontSize: fontSize - 0.5)
                                : null,
                          ),
                          SizedBox(
                            width: 34,
                            child: Text(
                              fontSize.toStringAsFixed(fontSize % 1 == 0 ? 0 : 1),
                              textAlign: TextAlign.center,
                              style: ShellyText.data.copyWith(fontSize: 13, color: ShellyColors.ink),
                            ),
                          ),
                          stepper(
                            '+',
                            'Aumentar',
                            fontSize < TerminalSettingsController.maxFontSize
                                ? () => settings.change(fontSize: fontSize + 0.5)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              divider,
              item(Icons.power_settings_new, 'Desconectar', const Disconnect(), color: ShellyColors.danger),
            ],
          ),
        ),
      ),
    );
  }
}
