import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/screen_page.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../../../shared/presentation/widgets/shelly_fab.dart';
import '../../../hosts/application/hosts_providers.dart';
import '../../../hosts/domain/entities/host.dart';
import '../../../terminal/application/open_sessions.dart';
import '../../domain/entities/snippet.dart';
import '../snippets_view_model.dart';
import '../widgets/snippet_sheets.dart';
import '../../../../core/i18n.dart';

class SnippetsView extends ConsumerWidget {
  const SnippetsView({super.key, this.back});

  /// Label of the screen it was opened from; it then brings its own Scaffold.
  final String? back;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snippets = ref.watch(snippetsViewModelProvider);
    final viewModel = ref.read(snippetsViewModelProvider.notifier);
    final page = ScreenPage(
      title: tr('Snippets'),
      back: back,
      fab: ShellyFab(
        tooltip: tr('Nuevo snippet'),
        onPressed: () => showSnippetEditor(context, save: viewModel.save),
      ),
      child: switch (snippets) {
        AsyncData(value: final snippets) when snippets.isEmpty => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              tr('Guarda comandos que repites. Con {{variable}} te pide el valor al ejecutarlo.'),
              textAlign: TextAlign.center,
              style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkMuted),
            ),
          ),
        ),
        AsyncData(value: final snippets) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
          itemCount: snippets.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => ShellyCard(
            children: [
              _SnippetTile(
                snippet: snippets[i],
                onTap: () => _actions(context, ref, snippets[i]),
                onRun: () => _run(context, ref, snippets[i]),
              ),
            ],
          ),
        ),
        AsyncError(:final error) => Center(
          child: Text(
            error is Failure ? error.message : tr('No se pudieron leer los snippets'),
            style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
    if (back == null) return page;
    // Opens above the home shell, so it brings its own Scaffold for Material text styles and the bottom inset.
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(top: false, child: page),
    );
  }

  Future<void> _run(BuildContext context, WidgetRef ref, Snippet snippet) async {
    final hosts = switch (await ref.read(loadHostListProvider)()) {
      Ok(:final value) => [for (final section in value) ...section.hosts],
      Err() => const <Host>[],
    };
    if (!context.mounted) return;
    if (hosts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Primero añade un host'))));
      return;
    }
    final command = await fillSnippetVariables(context, snippet);
    if (command == null || !context.mounted) return;
    final chosen = await showModalBottomSheet<List<Host>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RunOnSheet(hosts: hosts),
    );
    if (chosen == null || chosen.isEmpty || !context.mounted) return;

    final sessions = ref.read(openSessionsProvider.notifier);
    final shown = sessions.open(chosen.first.id, command: command);
    for (final host in chosen.skip(1)) {
      sessions.open(host.id, command: command, background: true);
    }
    await context.push('/terminal/$shown');
  }

  Future<void> _actions(BuildContext context, WidgetRef ref, Snippet snippet) async {
    final viewModel = ref.read(snippetsViewModelProvider.notifier);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: ShellyColors.inkSecondary),
              title: Text(tr('Editar')),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: ShellyColors.danger),
              title: Text(tr('Eliminar'), style: ShellyText.body.copyWith(color: ShellyColors.danger)),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case 'edit':
        await showSnippetEditor(
          context,
          snippet: snippet,
          save: (draft) => viewModel.save(draft, existing: snippet),
        );
      case 'delete':
        await viewModel.delete(snippet.id);
    }
  }
}

class _SnippetTile extends StatelessWidget {
  const _SnippetTile({required this.snippet, required this.onTap, required this.onRun});

  final Snippet snippet;
  final VoidCallback onTap;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          snippet.name,
                          overflow: TextOverflow.ellipsis,
                          style: ShellyText.body.copyWith(color: ShellyColors.ink, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (snippet.runOnConnect) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2E2414),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            tr('al conectar'),
                            style: ShellyText.caption.copyWith(
                              fontSize: 11,
                              color: ShellyColors.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    snippet.command,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ShellyText.data.copyWith(color: ShellyColors.inkSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Material(
              color: const Color(0xFF262B33),
              borderRadius: BorderRadius.circular(12),
              child: IconButton(
                tooltip: tr('Ejecutar {0}', [snippet.name]),
                onPressed: onRun,
                icon: const Icon(Icons.play_arrow_rounded, color: ShellyColors.accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RunOnSheet extends StatefulWidget {
  const _RunOnSheet({required this.hosts});

  final List<Host> hosts;

  @override
  State<_RunOnSheet> createState() => _RunOnSheetState();
}

class _RunOnSheetState extends State<_RunOnSheet> {
  final _selected = <Host>{};

  @override
  Widget build(BuildContext context) {
    final count = _selected.length;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(tr('Ejecutar en'), style: ShellyText.title.copyWith(color: ShellyColors.ink)),
                  ),
                  TextButton(
                    onPressed: () => setState(
                      () =>
                          _selected.length == widget.hosts.length ? _selected.clear() : _selected.addAll(widget.hosts),
                    ),
                    child: Text(_selected.length == widget.hosts.length ? tr('Ninguno') : tr('Seleccionar todos')),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final host in widget.hosts)
                    CheckboxListTile(
                      value: _selected.contains(host),
                      onChanged: (on) => setState(() => on == true ? _selected.add(host) : _selected.remove(host)),
                      title: Text(host.alias, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                      subtitle: Text(hostTarget(host), style: ShellyText.data.copyWith(color: ShellyColors.inkMuted)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: FilledButton(
                onPressed: count == 0 ? null : () => Navigator.pop(context, _selected.toList()),
                child: Text(count <= 1 ? tr('Ejecutar') : tr('Ejecutar en {0} hosts', [count])),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
