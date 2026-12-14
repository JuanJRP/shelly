import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:xterm/xterm.dart';

import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/fields_dialog.dart';
import '../../../snippets/application/snippets_providers.dart';
import '../../../snippets/domain/entities/snippet.dart';
import '../../../snippets/domain/snippet_template.dart';
import '../../application/terminal_settings_providers.dart';
import '../../domain/terminal_settings.dart';
import '../terminal_theme.dart';
import '../view_models/terminal_view_model.dart';
import '../../../../core/i18n.dart';

enum PanelTab {
  keys('Teclas'),
  snippets('Snippets'),
  history('Historial'),
  appearance('Apariencia');

  const PanelTab(this._label);

  final String _label;

  String get label => tr(_label);
}

/// Takes the place of the on-screen keyboard, at about its height.
class TerminalPanel extends ConsumerStatefulWidget {
  const TerminalPanel({super.key, required this.sessionId, required this.onPaste, required this.savedHost});

  final String sessionId;
  final VoidCallback onPaste;

  /// Whether the session is to a saved host, which can keep the look chosen here.
  final bool savedHost;

  static const height = 300.0;

  @override
  ConsumerState<TerminalPanel> createState() => _TerminalPanelState();
}

class _TerminalPanelState extends ConsumerState<TerminalPanel> {
  PanelTab _tab = PanelTab.keys;

  late final TerminalViewModel _viewModel = ref.read(terminalViewModelProvider(widget.sessionId).notifier);

  @override
  Widget build(BuildContext context) {
    // A Material rather than a colored box, so the rows' ink shows on it.
    return Material(
      color: const Color(0xFF14171B),
      shape: const Border(top: BorderSide(color: ShellyColors.border)),
      child: SizedBox(
        height: TerminalPanel.height,
        child: Column(
          children: [
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  for (final tab in PanelTab.values)
                    Expanded(
                      child: Semantics(
                        selected: tab == _tab,
                        button: true,
                        child: InkWell(
                          onTap: () => setState(() => _tab = tab),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  width: 2,
                                  color: tab == _tab ? ShellyColors.accent : Colors.transparent,
                                ),
                              ),
                            ),
                            child: Text(
                              tab.label,
                              style: ShellyText.bodySmall.copyWith(
                                color: tab == _tab ? ShellyColors.ink : ShellyColors.inkMuted,
                                fontWeight: tab == _tab ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: switch (_tab) {
                PanelTab.keys => _KeysTab(viewModel: _viewModel, onPaste: widget.onPaste),
                PanelTab.snippets => _SnippetsTab(viewModel: _viewModel),
                PanelTab.history => _HistoryTab(viewModel: _viewModel),
                PanelTab.appearance => _AppearanceTab(sessionId: widget.sessionId, savedHost: widget.savedHost),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _KeysTab extends ConsumerWidget {
  const _KeysTab({required this.viewModel, required this.onPaste});

  final TerminalViewModel viewModel;
  final VoidCallback onPaste;

  static const _keys = [
    ('esc', TerminalKey.escape),
    ('tab', TerminalKey.tab),
    ('↑', TerminalKey.arrowUp),
    ('del', TerminalKey.delete),
    ('home', TerminalKey.home),
    ('←', TerminalKey.arrowLeft),
    ('↓', TerminalKey.arrowDown),
    ('→', TerminalKey.arrowRight),
    ('end', TerminalKey.end),
    ('pgup', TerminalKey.pageUp),
    ('pgdn', TerminalKey.pageDown),
    ('ins', TerminalKey.insert),
    ('F1', TerminalKey.f1),
    ('F2', TerminalKey.f2),
    ('F3', TerminalKey.f3),
    ('F4', TerminalKey.f4),
    ('F5', TerminalKey.f5),
    ('F6', TerminalKey.f6),
    ('F7', TerminalKey.f7),
    ('F8', TerminalKey.f8),
    ('F9', TerminalKey.f9),
    ('F10', TerminalKey.f10),
    ('F11', TerminalKey.f11),
    ('F12', TerminalKey.f12),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(terminalViewModelProvider(viewModel.sessionId));
    Widget key(String label, VoidCallback onTap, {bool active = false, String? semantics}) => Semantics(
      label: semantics,
      button: true,
      child: Material(
        color: active ? ShellyColors.accentTint : ShellyColors.surfaceKey,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Center(
            child: Text(label, style: ShellyText.key.copyWith(color: active ? ShellyColors.accent : ShellyColors.ink)),
          ),
        ),
      ),
    );
    return GridView.count(
      crossAxisCount: 4,
      padding: const EdgeInsets.all(10),
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      childAspectRatio: 2.2,
      children: [
        key(tr('Pegar'), onPaste),
        key('ctrl', viewModel.toggleCtrl, active: state.ctrl, semantics: tr('Control')),
        key('alt', viewModel.toggleAlt, active: state.alt, semantics: tr('Alt')),
        key(tr('Personalizar'), () => context.push('/settings/keys')),
        for (final (label, terminalKey) in _keys) key(label, () => viewModel.sendKey(terminalKey)),
      ],
    );
  }
}

/// Asks for the snippet's `{{variables}}`; null if the user backs out.
Future<String?> _fill(BuildContext context, Snippet snippet) async {
  final names = snippetVariables(snippet.command);
  if (names.isEmpty) return snippet.command;
  final values = await showFieldsDialog(context, title: snippet.name, fields: names, confirm: tr('Listo'));
  return values == null ? null : fillSnippet(snippet.command, values);
}

class _SnippetsTab extends ConsumerStatefulWidget {
  const _SnippetsTab({required this.viewModel});

  final TerminalViewModel viewModel;

  @override
  ConsumerState<_SnippetsTab> createState() => _SnippetsTabState();
}

class _SnippetsTabState extends ConsumerState<_SnippetsTab> {
  List<Snippet>? _snippets;
  String _query = '';

  @override
  void initState() {
    super.initState();
    ref.read(snippetRepositoryProvider).getAll().then((result) {
      if (!mounted) return;
      setState(
        () => _snippets = switch (result) {
          Ok(:final value) => value..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
          Err() => const [],
        },
      );
    });
  }

  Future<void> _use(Snippet snippet, {required bool run}) async {
    final command = await _fill(context, snippet);
    if (command == null) return;
    if (run) {
      widget.viewModel.run(command);
    } else {
      widget.viewModel.paste(command);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snippets = _snippets;
    if (snippets == null) return const Center(child: CircularProgressIndicator());
    if (snippets.isEmpty) {
      return _Empty(
        text: tr('Todavía no hay snippets. Se crean en Ajustes > Snippets.'),
        action: TextButton(onPressed: () => context.push('/settings/snippets'), child: Text(tr('Crear snippet'))),
      );
    }
    final query = _query.toLowerCase();
    final shown = [
      for (final s in snippets)
        if (s.name.toLowerCase().contains(query) || s.command.toLowerCase().contains(query)) s,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
          child: TextField(
            onChanged: (value) => setState(() => _query = value),
            style: ShellyText.bodySmall.copyWith(color: ShellyColors.ink),
            decoration: InputDecoration(
              isDense: true,
              hintText: tr('Buscar snippet'),
              prefixIcon: Icon(Icons.search, size: 18),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            children: [
              for (final snippet in shown)
                _CommandRow(
                  title: snippet.name,
                  command: snippet.command,
                  onPaste: () => _use(snippet, run: false),
                  onRun: () => _use(snippet, run: true),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HistoryTab extends ConsumerWidget {
  const _HistoryTab({required this.viewModel});

  final TerminalViewModel viewModel;

  Future<void> _saveAsSnippet(BuildContext context, WidgetRef ref, String command) async {
    final values = await showFieldsDialog(
      context,
      title: tr('Guardar como snippet'),
      fields: [tr('Nombre')],
      confirm: tr('Guardar'),
    );
    final name = values?[tr('Nombre')];
    if (name == null || !context.mounted) return;
    final result = await ref.read(saveSnippetProvider)((name: name, command: command, runOnConnect: false));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          Ok(value: final snippet) => tr('{0} guardado en Snippets', [snippet.name]),
          Err(:final failure) => failure.message,
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = viewModel.history;
    if (history.isEmpty) {
      return _Empty(text: tr('Aquí salen los comandos que ejecutes en este host.'));
    }
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      children: [
        for (final command in history)
          _CommandRow(
            command: command,
            onPaste: () => viewModel.paste(command),
            onRun: () => viewModel.run(command),
            onSave: () => _saveAsSnippet(context, ref, command),
          ),
      ],
    );
  }
}

class _CommandRow extends StatelessWidget {
  const _CommandRow({this.title, required this.command, required this.onPaste, required this.onRun, this.onSave});

  final String? title;
  final String command;
  final VoidCallback onPaste;
  final VoidCallback onRun;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final label = title ?? command;
    return ListTile(
      dense: true,
      onTap: onPaste,
      title: title == null ? null : Text(title!, style: ShellyText.bodySmall.copyWith(color: ShellyColors.ink)),
      subtitle: Text(
        command,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ShellyText.data.copyWith(color: title == null ? ShellyColors.ink : ShellyColors.inkMuted),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onSave != null)
            IconButton(
              tooltip: tr('Guardar {0} como snippet', [label]),
              onPressed: onSave,
              icon: const Icon(Icons.bookmark_add_outlined, size: 20, color: ShellyColors.inkSecondary),
            ),
          IconButton(
            tooltip: tr('Pegar {0}', [label]),
            onPressed: onPaste,
            icon: const Icon(Icons.content_paste_go, size: 20, color: ShellyColors.inkSecondary),
          ),
          IconButton(
            tooltip: tr('Ejecutar {0}', [label]),
            onPressed: onRun,
            icon: const Icon(Icons.play_arrow, size: 22, color: ShellyColors.accent),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkMuted),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

class _AppearanceTab extends ConsumerWidget {
  const _AppearanceTab({required this.sessionId, required this.savedHost});

  final String sessionId;
  final bool savedHost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = terminalViewModelProvider(sessionId);
    final viewModel = ref.read(provider.notifier);
    final state = ref.watch(provider);
    final global = ref.watch(terminalSettingsProvider);
    final settings = ref.read(terminalSettingsProvider.notifier);
    final theme = state.theme ?? global.theme;
    final font = state.font ?? global.font;
    final fontSize = global.fontSize;

    Future<void> saveForHost() async {
      final result = await viewModel.saveAppearanceForHost();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(switch (result) {
            Ok() => tr('Guardado: este host abre siempre con este aspecto'),
            Err(:final failure) => failure.message,
          }),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(tr('Tamaño'), style: ShellyText.bodySmall.copyWith(color: ShellyColors.ink)),
            ),
            IconButton(
              tooltip: tr('Reducir texto'),
              onPressed: fontSize > TerminalSettingsController.minFontSize
                  ? () => settings.change(fontSize: fontSize - 0.5)
                  : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 40,
              child: Text(
                fontSize.toStringAsFixed(fontSize % 1 == 0 ? 0 : 1),
                textAlign: TextAlign.center,
                style: ShellyText.data.copyWith(fontSize: 13, color: ShellyColors.ink),
              ),
            ),
            IconButton(
              tooltip: tr('Aumentar texto'),
              onPressed: fontSize < TerminalSettingsController.maxFontSize
                  ? () => settings.change(fontSize: fontSize + 0.5)
                  : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final option in TerminalFont.values)
              ChoiceChip(
                label: Text(option.label),
                selected: option == font,
                onSelected: (_) => viewModel.setAppearance(font: option),
              ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.6,
          children: [
            for (final option in TerminalThemeId.values)
              _ThemeCard(
                id: option,
                selected: option == theme,
                onTap: () => viewModel.setAppearance(theme: option),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                tr('Los cambios valen para esta sesión.'),
                style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
              ),
            ),
            if (savedHost) TextButton(onPressed: saveForHost, child: Text(tr('Guardar para el host'))),
          ],
        ),
      ],
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.id, required this.selected, required this.onTap});

  final TerminalThemeId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = terminalThemeFor(id);
    return Semantics(
      selected: selected,
      button: true,
      label: tr('Tema {0}', [id.label]),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? ShellyColors.accent : ShellyColors.border, width: selected ? 2 : 1),
          ),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r'$ ls', style: ShellyText.data.copyWith(fontSize: 10, color: theme.foreground)),
                Row(
                  children: [
                    for (final color in [theme.green, theme.blue, theme.yellow, theme.red])
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(right: 3, top: 3),
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      ),
                  ],
                ),
                const Spacer(),
                Text(id.label, style: ShellyText.caption.copyWith(fontSize: 11, color: theme.foreground)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
