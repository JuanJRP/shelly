import 'package:flutter/material.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../domain/entities/host.dart';
import 'host_badge.dart';

class HostTile extends StatelessWidget {
  const HostTile({super.key, required this.host, required this.color, required this.onTap, required this.onLongPress});

  final Host host;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                    style: ShellyText.body.copyWith(color: ShellyColors.ink),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hostTarget(host),
                    style: ShellyText.data.copyWith(color: ShellyColors.inkMuted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Text(host.protocol.name.toUpperCase(), style: ShellyText.data.copyWith(color: ShellyColors.inkMuted)),
          ],
        ),
      ),
    );
  }
}
