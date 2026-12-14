import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:xterm/xterm.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/choice_sheet.dart';
import '../../../connection/application/use_cases/connect_to_host.dart';
import '../../domain/latency.dart';
import '../../domain/local_shell.dart';
import '../../domain/quick_connect.dart';
import '../../domain/search.dart';
import '../../domain/serial.dart';
import '../terminal_theme.dart';
import '../../application/open_sessions.dart';
import '../../application/terminal_settings_providers.dart';
import '../view_models/terminal_view_model.dart';
import '../widgets/terminal_menu.dart';
import '../../../../shared/presentation/widgets/connection_dialogs.dart';
import '../widgets/key_bar.dart';
import '../widgets/new_session.dart';
import '../widgets/terminal_panel.dart';
import '../widgets/terminal_gestures.dart';
import '../../../../core/i18n.dart';

class TerminalScreen extends ConsumerStatefulWidget {
  const TerminalScreen({
    super.key,
    required this.sessionId,
    required this.onSwitch,
    required this.onClose,
    this.split,
    this.onToggleSplit,
  });

  final String sessionId;
  final ValueChanged<String> onSwitch;
  final VoidCallback onClose;

  /// Null where the screen is too narrow to split.
  final bool? split;
  final VoidCallback? onToggleSplit;

  @override
  ConsumerState<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends ConsumerState<TerminalScreen> implements ConnectionPrompts {
  late final TerminalViewModel _viewModel = ref.read(terminalViewModelProvider(widget.sessionId).notifier);
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _query = TextEditingController();
  bool _searching = false;
  List<TextMatch> _matches = const [];
  int _current = 0;

  @override
  void dispose() {
    if (identical(_viewModel.prompts, this)) _viewModel.prompts = const NoPrompts();
    _viewModel.clearHighlights();
    _focus.dispose();
    _scroll.dispose();
    _query.dispose();
    super.dispose();
  }

  void _toggleKeyboard() {
    if (_focus.hasFocus) {
      _focus.unfocus();
    } else {
      _focus.requestFocus();
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    }
  }

  Future<void> _copy() async {
    final text = _viewModel.takeSelection();
    if (text == null || text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Copiado'))));
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text case final text? when text.isNotEmpty) _viewModel.paste(text);
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
    _viewModel.prompts = this;
    WidgetsBinding.instance.addPostFrameCallback((_) => _viewModel.start());
  }

  @override
  Future<String?> askUsername(String hostAlias) =>
      showTextPrompt(context, title: tr('Usuario'), subtitle: hostAlias, hint: 'root');

  @override
  Future<String?> askPassword(String target) =>
      showTextPrompt(context, title: tr('Contraseña'), subtitle: target, hint: tr('Contraseña'), obscure: true);

  @override
  Future<bool> confirmHostKey(String hostAlias, HostKeyPrompt prompt) => showHostKeyDialog(context, hostAlias, prompt);

  void _close() {
    _viewModel.close();
    widget.onClose();
  }

  void _search(String query) {
    final matches = _viewModel.search(query);
    setState(() {
      _matches = matches;
      _current = matches.isEmpty ? 0 : matches.length - 1;
    });
    _showMatch();
  }

  void _step(int delta) {
    if (_matches.isEmpty) return;
    setState(() => _current = (_current + delta) % _matches.length);
    _showMatch();
  }

  void _showMatch() {
    _viewModel.highlight(_matches, _current);
    if (_matches.isEmpty || !_scroll.hasClients) return;
    final fontSize = ref.read(terminalSettingsProvider).fontSize;
    final lineHeight = fontSize * shellyTerminalStyle.height;
    final target = _matches[_current].row * lineHeight - _scroll.position.viewportDimension / 2;
    _scroll.jumpTo(target.clamp(0, _scroll.position.maxScrollExtent));
  }

  void _closeSearch() {
    _viewModel.clearHighlights();
    _query.clear();
    setState(() {
      _searching = false;
      _matches = const [];
    });
  }

  bool _panelOpen = false;

  void _togglePanel() {
    if (_panelOpen) {
      setState(() => _panelOpen = false);
      _focus.requestFocus();
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    } else {
      _focus.unfocus();
      setState(() => _panelOpen = true);
    }
  }

  // The keyboard and the panel share the same space, so bringing one up puts the other away.
  void _focusChanged() {
    if (_focus.hasFocus && _panelOpen) setState(() => _panelOpen = false);
  }

  bool get _savedHost {
    final hostId = _viewModel.hostId;
    return hostId != null &&
        hostId != localShellHostId &&
        parseSerialHostId(hostId) == null &&
        parseQuickHostId(hostId) == null;
  }

  Future<void> _pickSession() async {
    final sessions = ref.read(openSessionsProvider);
    final picked = await showChoiceSheet<String>(
      context,
      title: tr('Sesiones'),
      choices: [
        for (final s in sessions)
          (
            value: s.id,
            label: s.title.isEmpty ? tr('Conectando…') : s.title,
            detail: s.status.label,
            selected: s.id == widget.sessionId,
          ),
      ],
    );
    if (picked != null && picked.value != widget.sessionId && mounted) widget.onSwitch(picked.value);
  }

  Future<void> _newSession() async {
    final hostId = _viewModel.hostId;
    final title = ref.read(terminalViewModelProvider(widget.sessionId)).title;
    final choice = await showNewSessionSheet(
      context,
      hostTitle: _savedHost ? title : null,
      folder: _viewModel.workingDirectory,
    );
    if (choice == null || !mounted) return;
    final sessions = ref.read(openSessionsProvider.notifier);
    switch (choice) {
      case NewSessionChoice.sameHost:
        if (hostId != null) widget.onSwitch(sessions.open(hostId));
      case NewSessionChoice.files:
        final folder = _viewModel.workingDirectory;
        if (hostId != null) {
          await context.push(Uri(path: '/files/$hostId', queryParameters: {'path': ?folder}).toString());
        }
      case NewSessionChoice.otherHost:
        context.go('/hosts');
      case NewSessionChoice.localShell:
        widget.onSwitch(sessions.open(localShellHostId));
      case NewSessionChoice.serial:
        if (await pickSerialHostId(context, ref) case final id?) widget.onSwitch(sessions.open(id));
    }
  }

  Future<void> _openMenu() async {
    final action = await showTerminalMenu(context, currentSessionId: widget.sessionId, split: widget.split);
    if (action == null || !mounted) return;
    final sessions = ref.read(openSessionsProvider.notifier);
    switch (action) {
      case SwitchSession(:final id):
        widget.onSwitch(id);
      case DuplicateSession():
        final hostId = _viewModel.hostId;
        if (hostId != null) widget.onSwitch(sessions.open(hostId));
      case ToggleSplit():
        widget.onToggleSplit?.call();
      case Disconnect():
        _close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = terminalViewModelProvider(widget.sessionId);
    final sessionCount = ref.watch(openSessionsProvider.select((sessions) => sessions.length));
    final state = ref.watch(provider);
    final global = ref.watch(terminalSettingsProvider);
    final settings = (
      theme: state.theme ?? global.theme,
      font: state.font ?? global.font,
      fontSize: global.fontSize,
      keys: global.keys,
      haptics: global.haptics,
      logSessions: global.logSessions,
      suggestCommands: global.suggestCommands,
    );
    final theme = terminalThemeFor(settings.theme);
    ref.listen(provider, (_, next) {
      if (next.status is ConnectionCancelled) _close();
    });

    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Column(
          children: [
            if (_searching)
              _SearchBar(
                controller: _query,
                label: _matches.isEmpty ? (_query.text.isEmpty ? '' : '0/0') : '${_current + 1}/${_matches.length}',
                onChanged: _search,
                onPrevious: () => _step(-1),
                onNext: () => _step(1),
                onClose: _closeSearch,
              )
            else
              _StatusLine(
                background: theme.background,
                detail: state.detail,
                latency: _viewModel.latency,
                status: state.status,
                actions: [
                  ListenableBuilder(
                    listenable: _viewModel.controller,
                    builder: (_, _) => _viewModel.controller.selection == null
                        ? const SizedBox.shrink()
                        : IconButton(
                            tooltip: tr('Copiar selección'),
                            onPressed: _copy,
                            icon: const Icon(Icons.copy, size: 20, color: ShellyColors.accent),
                          ),
                  ),
                  IconButton(
                    tooltip: tr('Pegar'),
                    onPressed: state.status is Connected ? _paste : null,
                    icon: const Icon(Icons.content_paste, size: 20, color: ShellyColors.inkSecondary),
                  ),
                  IconButton(
                    tooltip: tr('Buscar en la salida'),
                    onPressed: () => setState(() => _searching = true),
                    icon: const Icon(Icons.search, size: 20, color: ShellyColors.inkSecondary),
                  ),
                  IconButton(
                    tooltip: tr('Menú de la terminal'),
                    onPressed: _openMenu,
                    icon: const Icon(Icons.more_vert, size: 20, color: ShellyColors.inkSecondary),
                  ),
                ],
              ),
            Expanded(
              child: Stack(
                children: [
                  TerminalGestures(
                    fontSize: settings.fontSize,
                    cellWidth: settings.fontSize * 0.6,
                    onZoom: (size) => ref.read(terminalSettingsProvider.notifier).change(fontSize: size),
                    onArrow: state.status is Connected ? _viewModel.sendKey : null,
                    child: TerminalView(
                      _viewModel.terminal,
                      controller: _viewModel.controller,
                      scrollController: _scroll,
                      focusNode: _focus,
                      theme: theme,
                      textStyle: terminalStyleFor(settings),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      autofocus: true,
                      keyboardType: TextInputType.visiblePassword,
                    ),
                  ),
                  if (state.status case Disconnected(:final error))
                    _DisconnectedPanel(error: error, onReconnect: _viewModel.connect, onClose: _close),
                ],
              ),
            ),
            if (state.status is Connected)
              ValueListenableBuilder(
                valueListenable: _viewModel.suggestions,
                builder: (_, suggestions, _) => suggestions.isEmpty
                    ? const SizedBox.shrink()
                    : SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          children: [
                            for (final command in suggestions)
                              Padding(
                                padding: const EdgeInsets.only(right: 6, top: 4),
                                child: ActionChip(
                                  label: Text(command, style: ShellyText.data.copyWith(color: ShellyColors.ink)),
                                  onPressed: () => _viewModel.complete(command),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            _SessionDock(
              title: state.title,
              sessionCount: sessionCount,
              panelOpen: _panelOpen,
              onBack: () => context.go('/sessions'),
              onPick: _pickSession,
              onClose: _close,
              onNew: _newSession,
              onTogglePanel: _togglePanel,
            ),
            if (state.status is Connected && !_panelOpen)
              KeyBar(
                ctrl: state.ctrl,
                alt: state.alt,
                onToggleCtrl: _viewModel.toggleCtrl,
                onToggleAlt: _viewModel.toggleAlt,
                onKey: _viewModel.sendKey,
                onText: _viewModel.sendText,
                onToggleKeyboard: _toggleKeyboard,
                keys: settings.keys,
                haptics: settings.haptics,
              ),
            if (_panelOpen) TerminalPanel(sessionId: widget.sessionId, onPaste: _paste, savedHost: _savedHost),
          ],
        ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.background,
    required this.detail,
    required this.latency,
    required this.status,
    required this.actions,
  });

  final Color background;
  final String detail;
  final ValueListenable<Duration?> latency;
  final TerminalStatus status;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      Connected() => (detail, ShellyColors.success),
      Reconnecting(:final attempt) => (tr('Reconectando ({0})…', [attempt]), ShellyColors.accent),
      Connecting() || ConnectionCancelled() => (tr('Conectando…'), ShellyColors.accent),
      Disconnected() => (tr('Desconectado'), ShellyColors.inkMuted),
    };
    return Container(
      height: 44,
      color: background,
      padding: const EdgeInsets.only(left: 14, right: 2),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: color, blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: latency,
              builder: (_, took, _) => Text(
                status is Connected && took != null ? '$label · ${formatLatency(took)}' : label,
                overflow: TextOverflow.ellipsis,
                style: ShellyText.data.copyWith(color: ShellyColors.inkMuted),
              ),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Where the session is in the app: back to Sessions, which one is shown, another one, and the panel.
class _SessionDock extends StatelessWidget {
  const _SessionDock({
    required this.title,
    required this.sessionCount,
    required this.panelOpen,
    required this.onBack,
    required this.onPick,
    required this.onClose,
    required this.onNew,
    required this.onTogglePanel,
  });

  final String title;
  final int sessionCount;
  final bool panelOpen;
  final VoidCallback onBack;
  final VoidCallback onPick;
  final VoidCallback onClose;
  final VoidCallback onNew;
  final VoidCallback onTogglePanel;

  @override
  Widget build(BuildContext context) {
    final name = title.isEmpty ? tr('Conectando…') : title;
    final initials = title.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: const BoxDecoration(
        color: Color(0xFF1A1D23),
        border: Border(top: BorderSide(color: ShellyColors.border)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: tr('Sesiones'),
            onPressed: onBack,
            icon: const Icon(Icons.chevron_left, size: 26, color: ShellyColors.inkSecondary),
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: tr('Cambiar de sesión, {0}', [name]),
              child: Material(
                color: ShellyColors.surfaceKey,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: onPick,
                  child: SizedBox(
                    height: 38,
                    child: Row(
                      children: [
                        const SizedBox(width: 5),
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: ShellyColors.accentTint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: ExcludeSemantics(
                            child: Text(
                              initials.length > 2 ? initials.substring(0, 2) : initials,
                              style: ShellyText.caption.copyWith(
                                color: ShellyColors.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ExcludeSemantics(
                            child: Text(
                              name,
                              overflow: TextOverflow.ellipsis,
                              style: ShellyText.bodySmall.copyWith(
                                color: ShellyColors.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        if (sessionCount > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                            decoration: BoxDecoration(
                              color: ShellyColors.accent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              '$sessionCount',
                              semanticsLabel: tr('{0} sesiones abiertas', [sessionCount]),
                              style: ShellyText.caption.copyWith(
                                color: ShellyColors.onAccent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        IconButton(
                          tooltip: tr('Cerrar sesión'),
                          visualDensity: VisualDensity.compact,
                          onPressed: onClose,
                          icon: const Icon(Icons.close, size: 18, color: ShellyColors.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: tr('Nueva sesión'),
            onPressed: onNew,
            icon: const Icon(Icons.add, color: ShellyColors.inkSecondary),
          ),
          IconButton(
            tooltip: panelOpen ? tr('Mostrar teclado') : tr('Panel de la terminal'),
            onPressed: onTogglePanel,
            icon: Icon(
              panelOpen ? Icons.keyboard_outlined : Icons.grid_view,
              color: panelOpen ? ShellyColors.accent : ShellyColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.label,
    required this.onChanged,
    required this.onPrevious,
    required this.onNext,
    required this.onClose,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: const BoxDecoration(
        color: ShellyColors.surfaceSunken,
        border: Border(bottom: BorderSide(color: ShellyColors.divider)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: tr('Cerrar búsqueda'),
            onPressed: onClose,
            icon: const Icon(Icons.close, color: ShellyColors.inkSecondary),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: true,
              autocorrect: false,
              onChanged: onChanged,
              onSubmitted: (_) => onPrevious(),
              style: ShellyText.terminal.copyWith(color: ShellyColors.ink),
              decoration: InputDecoration(
                hintText: tr('Buscar en la salida'),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
              ),
            ),
          ),
          Text(label, style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted)),
          IconButton(
            tooltip: tr('Anterior'),
            onPressed: onPrevious,
            icon: const Icon(Icons.keyboard_arrow_up, color: ShellyColors.inkSecondary),
          ),
          IconButton(
            tooltip: tr('Siguiente'),
            onPressed: onNext,
            icon: const Icon(Icons.keyboard_arrow_down, color: ShellyColors.inkSecondary),
          ),
        ],
      ),
    );
  }
}

class _DisconnectedPanel extends StatelessWidget {
  const _DisconnectedPanel({required this.error, required this.onReconnect, required this.onClose});

  final String? error;
  final VoidCallback onReconnect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ShellyColors.surfaceOverlay,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ShellyColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              error == null ? tr('Sesión terminada') : tr('No se pudo conectar'),
              style: ShellyText.title.copyWith(color: ShellyColors.ink),
            ),
            if (error case final error?) ...[
              const SizedBox(height: 6),
              Text(error, style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger)),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: onClose,
                    style: TextButton.styleFrom(foregroundColor: ShellyColors.inkSecondary),
                    child: Text(tr('Cerrar')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(onPressed: onReconnect, child: Text(tr('Reconectar'))),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
