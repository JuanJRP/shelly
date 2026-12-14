import 'package:flutter/material.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../domain/entities/host.dart';
import 'host_badge.dart';
import '../../../../core/i18n.dart';

class HostTile extends StatelessWidget {
  const HostTile({
    super.key,
    required this.host,
    required this.color,
    required this.summary,
    required this.onTap,
    required this.onMenu,
  });

  final Host host;
  final Color color;

  /// See [hostSummary].
  final String summary;
  final VoidCallback onTap;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onMenu,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          children: [
            HostBadge(host: host, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    host.alias,
                    style: ShellyText.body.copyWith(color: ShellyColors.ink, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    summary,
                    style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: tr('Opciones de {0}', [host.alias]),
              onPressed: onMenu,
              icon: const Icon(Icons.chevron_right, color: ShellyColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
