import 'package:flutter/material.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../domain/entities/host.dart';
import 'host_badge.dart';
import '../../../../core/i18n.dart';

enum HostAction { connect, newSession, closeSessions, files, edit, copyAddress, delete }

/// [openSessions] adds the option to close them.
Future<HostAction?> showHostActions(BuildContext context, Host host, Color color, {int openSessions = 0}) {
  return showModalBottomSheet<HostAction>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                HostBadge(host: host, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        host.alias,
                        style: ShellyText.body.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: ShellyColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(hostTarget(host), style: ShellyText.data.copyWith(color: ShellyColors.inkMuted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _BigAction(
                    icon: Icons.terminal,
                    label: tr('Conectar'),
                    action: HostAction.connect,
                    primary: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BigAction(icon: Icons.folder_outlined, label: tr('Archivos'), action: HostAction.files),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Material(
              color: const Color(0xFF191C22),
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFF262A31)),
              ),
              child: Column(
                children: [
                  _ActionTile(icon: Icons.add, label: tr('Nueva sesión'), action: HostAction.newSession),
                  if (openSessions > 0) ...[
                    const Divider(height: 1, thickness: 1, color: ShellyColors.divider),
                    _ActionTile(
                      icon: Icons.link_off,
                      label: openSessions == 1 ? tr('Cerrar la sesión') : tr('Cerrar las {0} sesiones', [openSessions]),
                      action: HostAction.closeSessions,
                    ),
                  ],
                  const Divider(height: 1, thickness: 1, color: ShellyColors.divider),
                  _ActionTile(icon: Icons.edit_outlined, label: tr('Editar'), action: HostAction.edit),
                  const Divider(height: 1, thickness: 1, color: ShellyColors.divider),
                  _ActionTile(icon: Icons.content_copy, label: tr('Copiar dirección'), action: HostAction.copyAddress),
                  const Divider(height: 1, thickness: 1, color: ShellyColors.divider),
                  _ActionTile(
                    icon: Icons.delete_outline,
                    label: tr('Eliminar'),
                    action: HostAction.delete,
                    color: ShellyColors.danger,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BigAction extends StatelessWidget {
  const _BigAction({required this.icon, required this.label, required this.action, this.primary = false});

  final IconData icon;
  final String label;
  final HostAction action;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final foreground = primary ? ShellyColors.onAccent : ShellyColors.ink;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: primary ? null : const Color(0xFF20242B),
        border: primary ? null : Border.all(color: ShellyColors.border),
        gradient: primary
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [ShellyColors.accentLight, ShellyColors.accentDark],
              )
            : null,
        boxShadow: primary ? const [BoxShadow(color: Color(0x47F0A43A), blurRadius: 18, offset: Offset(0, 6))] : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.pop(context, action),
          child: SizedBox(
            height: 76,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: primary ? foreground : ShellyColors.inkSecondary),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: ShellyText.bodySmall.copyWith(fontSize: 13, fontWeight: FontWeight.w600, color: foreground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.label, required this.action, this.color = ShellyColors.ink});

  final IconData icon;
  final String label;
  final HostAction action;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 50,
      leading: Icon(icon, size: 20, color: color),
      title: Text(label, style: ShellyText.bodySmall.copyWith(color: color)),
      onTap: () => Navigator.pop(context, action),
    );
  }
}
