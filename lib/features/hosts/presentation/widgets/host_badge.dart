import 'package:flutter/material.dart';

import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../domain/entities/host.dart';

class HostBadge extends StatelessWidget {
  const HostBadge({super.key, required this.host, required this.color});

  final Host host;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final letters = host.alias.length < 2 ? host.alias : host.alias.substring(0, 2);
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(letters.toLowerCase(), style: ShellyText.key.copyWith(color: color)),
    );
  }
}

String hostTarget(Host host) {
  final user = host.username == null ? '' : '${host.username}@';
  final port = host.port.value == 22 ? '' : ':${host.port.value}';
  return '$user${host.address.value}$port';
}
