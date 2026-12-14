import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../terminal/application/open_sessions.dart';
import '../../../../core/i18n.dart';

enum _SessionAction { open, close }

/// An open session under its host in the list.
class SessionRow extends ConsumerWidget {
  const SessionRow({super.key, required this.session, required this.label, this.underHost = true});

  final OpenSession session;
  final String label;
  final bool underHost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = session.status.label;
    final dot = switch (session.status) {
      SessionStatus.connected => ShellyColors.success,
      SessionStatus.connecting || SessionStatus.reconnecting => ShellyColors.accent,
      SessionStatus.disconnected => ShellyColors.danger,
    };
    void open() => context.push('/terminal/${session.id}');
    return InkWell(
      onTap: open,
      child: Padding(
        padding: EdgeInsets.fromLTRB(underHost ? 62 : 14, 0, 4, 0),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label, style: ShellyText.bodySmall.copyWith(color: ShellyColors.ink)),
            ),
            Text(status, style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted)),
            PopupMenuButton<_SessionAction>(
              tooltip: tr('Opciones de {0}', [label]),
              icon: const Icon(Icons.more_vert, size: 20, color: ShellyColors.inkMuted),
              onSelected: (action) => switch (action) {
                _SessionAction.open => open(),
                _SessionAction.close => ref.read(openSessionsProvider.notifier).close(session.id),
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: _SessionAction.open, child: Text(tr('Abrir'))),
                PopupMenuItem(value: _SessionAction.close, child: Text(tr('Cerrar'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
