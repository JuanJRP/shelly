import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../domain/entities/host.dart';
import 'system_logos.dart';

class HostBadge extends StatelessWidget {
  const HostBadge({super.key, required this.host, required this.color});

  final Host host;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final letters = host.alias.length < 2 ? host.alias : host.alias.substring(0, 2);
    final logoColor = systemColors[host.system];
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: logoColor == null
          ? Text(letters.toLowerCase(), style: ShellyText.key.copyWith(color: color))
          : SvgPicture.asset(
              'assets/os/${host.system}.svg',
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(logoColor, BlendMode.srcIn),
            ),
    );
  }
}
