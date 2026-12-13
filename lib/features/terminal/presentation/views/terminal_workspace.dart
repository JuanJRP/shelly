import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../application/open_sessions.dart';
import 'terminal_screen.dart';

typedef Panes = ({String primary, String? secondary});

/// Picking the session already shown in the other pane swaps the two, so no session is shown twice.
Panes switchPane(Panes panes, {required bool primary, required String id}) => primary
    ? (primary: id, secondary: id == panes.secondary ? panes.primary : panes.secondary)
    : (primary: id == panes.primary ? panes.secondary! : panes.primary, secondary: id);

/// Closing either pane of a split leaves the other one alone on screen.
Panes closePane(Panes panes, {required bool primary}) =>
    (primary: primary ? panes.secondary! : panes.primary, secondary: null);

/// One session, or two side by side on screens wide enough for it (tablets and desktop).
class TerminalWorkspace extends ConsumerStatefulWidget {
  const TerminalWorkspace({super.key, required this.sessionId});

  final String sessionId;

  static const splitMinWidth = 840.0;

  @override
  ConsumerState<TerminalWorkspace> createState() => _TerminalWorkspaceState();
}

class _TerminalWorkspaceState extends ConsumerState<TerminalWorkspace> {
  late Panes _panes = (primary: widget.sessionId, secondary: null);

  String get _primary => _panes.primary;
  String? get _secondary => _panes.secondary;

  void _toggleSplit() {
    if (_secondary != null) return setState(() => _panes = (primary: _primary, secondary: null));
    final sessions = ref.read(openSessionsProvider.notifier);
    final other = ref.read(openSessionsProvider).where((s) => s.id != _primary).lastOrNull?.id;
    final hostId = sessions.byId(_primary)?.hostId;
    final secondary = other ?? (hostId == null ? null : sessions.open(hostId));
    if (secondary != null) setState(() => _panes = (primary: _primary, secondary: secondary));
  }

  void _switch(bool primary, String id) => setState(() => _panes = switchPane(_panes, primary: primary, id: id));

  void _close(bool primary) {
    if (_secondary == null) {
      Navigator.pop(context);
      return;
    }
    setState(() => _panes = closePane(_panes, primary: primary));
  }

  TerminalScreen _pane(String id, {required bool primary, required bool? split}) => TerminalScreen(
    key: ValueKey(id),
    sessionId: id,
    onSwitch: (id) => _switch(primary, id),
    onClose: () => _close(primary),
    split: split,
    onToggleSplit: _toggleSplit,
  );

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= TerminalWorkspace.splitMinWidth;
    final secondary = _secondary;
    if (!wide || secondary == null) return _pane(_primary, primary: true, split: wide ? false : null);
    return Row(
      children: [
        Expanded(child: _pane(_primary, primary: true, split: true)),
        const VerticalDivider(width: 1, color: ShellyColors.divider),
        Expanded(child: _pane(secondary, primary: false, split: true)),
      ],
    );
  }
}
