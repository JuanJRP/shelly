import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:xterm/xterm.dart';

import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/choice_sheet.dart';
import '../../../../shared/presentation/widgets/fields_dialog.dart';
import '../../../connection/application/use_cases/connect_to_host.dart';
import '../../../snippets/application/snippets_providers.dart';
import '../../../snippets/domain/entities/snippet.dart';
import '../../../snippets/domain/snippet_template.dart';
import '../../domain/search.dart';
import '../terminal_theme.dart';
import '../../application/open_sessions.dart';
import '../../application/terminal_settings_providers.dart';
import '../view_models/terminal_view_model.dart';
import '../widgets/terminal_menu.dart';
import '../../../../shared/presentation/widgets/connection_dialogs.dart';
import '../widgets/key_bar.dart';
import '../widgets/terminal_gestures.dart';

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
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copiado')));
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text case final text? when text.isNotEmpty) _viewModel.paste(text);
  }

  @override
  void initState() {
    super.initState();
    _viewModel.prompts = this;
    WidgetsBinding.instance.addPostFrameCallback((_) => _viewModel.start());
  }

  @override
  Future<String?> askUsername(String hostAlias) =>
      showTextPrompt(context, title: 'Usuario', subtitle: hostAlias, hint: 'root');

  @override
  Future<String?> askPassword(String target) =>
      showTextPrompt(context, title: 'Contraseña', subtitle: target, hint: 'Contraseña', obscure: true);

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

  Future<void> _runSnippet() async {
    final snippets = switch (await ref.read(snippetRepositoryProvider).getAll()) {
      Ok(:final value) => value..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
      Err() => const <Snippet>[],
    };
    if (!mounted) return;
    if (snippets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Todavía no hay snippets')));
      return;
    }
    final picked = await showChoiceSheet<Snippet>(
      context,
      title: 'Ejecutar snippet',
      choices: [
        for (final snippet in snippets) (value: snippet, label: snippet.name, detail: snippet.command, selected: false),
      ],
    );
    if (picked == null || !mounted) return;
    final snippet = picked.value;
    final names = snippetVariables(snippet.command);
    var command = snippet.command;
    if (names.isNotEmpty) {
      final values = await showFieldsDialog(context, title: snippet.name, fields: names, confirm: 'Ejecutar');
      if (values == null) return;
      command = fillSnippet(command, values);
    }
    _viewModel.run(command);
  }

  Future<void> _openMenu() async {
    final action = await showTerminalMenu(context, currentSessionId: widget.sessionId, split: widget.split);
    if (action == null || !mounted) return;
    final sessions = ref.read(openSessionsProvider.notifier);
    switch (action) {
      case SwitchSession(:final id):
        widget.onSwitch(id);
      case SearchOutput():
        setState(() => _searching = true);
      case NewSession():
        context.go('/hosts');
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
              _TopBar(
                background: theme.background,
                title: state.title,
                status: state.status,
                sessionCount: sessionCount,
                onBack: () => Navigator.maybePop(context),
                actions: [
                  ListenableBuilder(
                    listenable: _viewModel.controller,
                    builder: (_, _) => _viewModel.controller.selection == null
                        ? const SizedBox.shrink()
                        : IconButton(
                            tooltip: 'Copiar selección',
                            onPressed: _copy,
                            icon: const Icon(Icons.copy, color: ShellyColors.accent),
                          ),
                  ),
                  IconButton(
                    tooltip: 'Pegar',
                    onPressed: state.status is Connected ? _paste : null,
                    icon: const Icon(Icons.content_paste, color: ShellyColors.inkSecondary),
                  ),
                  IconButton(
                    tooltip: 'Snippets',
                    onPressed: state.status is Connected ? _runSnippet : null,
                    icon: const Icon(Icons.code, color: ShellyColors.inkSecondary),
                  ),
                  IconButton(
                    tooltip: 'Menú de la terminal',
                    onPressed: _openMenu,
                    icon: const Icon(Icons.more_vert, color: ShellyColors.inkSecondary),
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
            if (state.status is Connected)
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
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.background,
    required this.title,
    required this.status,
    required this.sessionCount,
    required this.onBack,
    required this.actions,
  });

  final Color background;
  final int sessionCount;

  final String title;
  final TerminalStatus status;
  final VoidCallback onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      Connected() => ('SSH · ${sessionCount == 1 ? '1 sesión' : '$sessionCount sesiones'}', ShellyColors.success),
      Reconnecting(:final attempt) => ('Reconectando ($attempt)…', ShellyColors.accent),
      Connecting() || ConnectionCancelled() => ('Conectando…', ShellyColors.accent),
      Disconnected() => ('Desconectado', ShellyColors.inkMuted),
    };
    return Container(
      height: 52,
      color: background,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Volver',
            onPressed: onBack,
            icon: const Icon(Icons.chevron_left, size: 26, color: ShellyColors.inkSecondary),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: ShellyText.body.copyWith(color: ShellyColors.ink, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: color, blurRadius: 6)],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: ShellyText.caption.copyWith(fontSize: 11, color: ShellyColors.inkMuted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ...actions,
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
            tooltip: 'Cerrar búsqueda',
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
              decoration: const InputDecoration(
                hintText: 'Buscar en la salida',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
              ),
            ),
          ),
          Text(label, style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted)),
          IconButton(
            tooltip: 'Anterior',
            onPressed: onPrevious,
            icon: const Icon(Icons.keyboard_arrow_up, color: ShellyColors.inkSecondary),
          ),
          IconButton(
            tooltip: 'Siguiente',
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
              error == null ? 'Sesión terminada' : 'No se pudo conectar',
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
                    child: const Text('Cerrar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(onPressed: onReconnect, child: const Text('Reconectar')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
