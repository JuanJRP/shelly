import 'package:flutter/material.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/outline_tag.dart';
import '../../domain/entities/host.dart';
import 'host_badge.dart';

class HostTile extends StatelessWidget {
  const HostTile({
    super.key,
    required this.host,
    required this.color,
    required this.onTap,
    required this.onLongPress,
    this.open = false,
    this.via,
  });

  /// Alias of the jump host this one connects through.
  final String? via;

  final Host host;
  final bool open;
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
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          host.alias,
                          style: ShellyText.body.copyWith(color: ShellyColors.ink, fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (open) ...[
                        const SizedBox(width: 8),
                        Semantics(
                          label: 'Sesión abierta',
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(color: ShellyColors.success, shape: BoxShape.circle),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    via == null ? hostTarget(host) : '${hostTarget(host)} vía $via',
                    style: ShellyText.data.copyWith(color: ShellyColors.inkMuted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            OutlineTag(host.protocol.name.toUpperCase()),
          ],
        ),
      ),
    );
  }
}
