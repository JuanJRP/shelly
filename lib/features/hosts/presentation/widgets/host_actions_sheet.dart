import 'package:flutter/material.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../domain/entities/host.dart';
import 'host_badge.dart';

enum HostAction { connect, edit, delete }

Future<HostAction?> showHostActions(BuildContext context, Host host, Color color) {
  return showModalBottomSheet<HostAction>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: HostBadge(host: host, color: color),
              title: Text(host.alias, style: ShellyText.title.copyWith(color: ShellyColors.ink)),
              subtitle: Text(hostTarget(host), style: ShellyText.data.copyWith(color: ShellyColors.inkMuted)),
            ),
            const Divider(color: ShellyColors.divider),
            _ActionTile(icon: Icons.terminal, label: 'Conectar', action: HostAction.connect),
            _ActionTile(icon: Icons.edit_outlined, label: 'Editar', action: HostAction.edit),
            _ActionTile(
              icon: Icons.delete_outline,
              label: 'Eliminar',
              action: HostAction.delete,
              color: ShellyColors.danger,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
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
      minTileHeight: 52,
      leading: Icon(icon, color: color),
      title: Text(label, style: ShellyText.body.copyWith(color: color)),
      onTap: () => Navigator.pop(context, action),
    );
  }
}
