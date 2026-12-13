import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/failure.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/screen_page.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../../../shared/presentation/widgets/shelly_fab.dart';
import '../../../sync/application/sync_providers.dart';
import '../../../sync/domain/sync.dart';
import '../../../terminal/application/open_sessions.dart';
import '../../../../shared/presentation/widgets/choice_sheet.dart';
import '../../../terminal/application/terminal_settings_providers.dart';
import '../../../terminal/domain/local_shell.dart';
import '../../../terminal/domain/serial.dart';
import '../../application/use_cases/load_host_list.dart';
import '../../domain/entities/host.dart';
import '../widgets/group_editor.dart';
import '../widgets/import_hosts.dart';
import '../view_models/hosts_view_model.dart';
import '../widgets/host_actions_sheet.dart';
import '../widgets/host_tile.dart';
import '../widgets/session_row.dart';
import '../widgets/system_logos.dart';

const _groupColors = [ShellyColors.accent, ShellyColors.groupTeal];

enum _HostsMenu { serial, localShell, import }

class HostsView extends ConsumerStatefulWidget {
  const HostsView({super.key});

  @override
  ConsumerState<HostsView> createState() => _HostsViewState();
}

class _HostsViewState extends ConsumerState<HostsView> {
  final _search = TextEditingController();
  String? _tag;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sections = ref.watch(hostsViewModelProvider);
    final sessions = ref.watch(openSessionsProvider);
    final identityUsers = ref.watch(identityUsernamesProvider).value ?? const {};
    final aliases = {
      for (final section in sections.value ?? const <HostSection>[])
        for (final host in section.hosts) host.id: host.alias,
    };
    return ScreenPage(
      title: 'Hosts',
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _SyncPill(),
          PopupMenuButton<_HostsMenu>(
            tooltip: 'Más',
            icon: const Icon(Icons.more_vert, color: ShellyColors.inkSecondary),
            onSelected: (choice) => switch (choice) {
              _HostsMenu.serial => _openSerial(context, ref),
              _HostsMenu.localShell => openTerminal(context, ref, localShellHostId),
              _HostsMenu.import => showImportHosts(context),
            },
            itemBuilder: (_) => [
              if (defaultTargetPlatform != TargetPlatform.iOS && defaultTargetPlatform != TargetPlatform.windows) ...[
                const PopupMenuItem(value: _HostsMenu.serial, child: Text('Serial USB')),
                const PopupMenuItem(value: _HostsMenu.localShell, child: Text('Shell local')),
              ],
              const PopupMenuItem(value: _HostsMenu.import, child: Text('Importar hosts')),
            ],
          ),
        ],
      ),
      fab: ShellyFab(tooltip: 'Nuevo host', onPressed: () => context.push('/hosts/new')),
      child: switch (sections) {
        AsyncData(value: final sections) when sections.isEmpty => const _EmptyHosts(),
        AsyncData(value: final all) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
          children: [
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Buscar host, usuario o etiqueta',
                prefixIcon: const Icon(Icons.search, color: ShellyColors.inkMuted),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Borrar búsqueda',
                        icon: const Icon(Icons.close, color: ShellyColors.inkMuted),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
            if (hostTags(all) case final tags when tags.isNotEmpty)
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final tag in [null, ...tags])
                      Padding(
                        padding: const EdgeInsets.only(right: 8, top: 8),
                        child: ChoiceChip(
                          label: Text(tag ?? 'Todos'),
                          selected: _tag == tag,
                          onSelected: (_) => setState(() => _tag = tag),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            if (sessions.where((s) => !aliases.containsKey(s.hostId)).toList() case final others
                when others.isNotEmpty) ...[
              const SectionHeader('Otras sesiones'),
              ShellyCard(
                children: [
                  for (final session in others)
                    SessionRow(
                      session: session,
                      label: session.title.isEmpty ? 'Sesión' : session.title,
                      underHost: false,
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            for (final (i, section) in filterHostSections(all, query: _search.text, tag: _tag).indexed) ...[
              GestureDetector(
                onLongPress: section.group == null ? null : () => showGroupEditor(context, ref, section.group!),
                child: SectionHeader(section.group?.name ?? 'Sin grupo', trailing: '${section.hosts.length}'),
              ),
              ShellyCard(
                children: [
                  for (final host in section.hosts)
                    Column(
                      children: [
                        HostTile(
                          host: host,
                          color: _groupColors[i % _groupColors.length],
                          summary: hostSummary(
                            host,
                            username:
                                host.username ??
                                section.group?.username ??
                                identityUsers[host.identityId ?? section.group?.identityId],
                            systemName: systemNames[host.system],
                            via: aliases[host.jumpHostId],
                          ),
                          onTap: () => openTerminal(context, ref, host.id),
                          onMenu: () => _showActions(context, host, _groupColors[i % _groupColors.length]),
                        ),
                        for (final (n, session) in sessions.where((s) => s.hostId == host.id).indexed)
                          SessionRow(session: session, label: 'Sesión ${n + 1}'),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
        AsyncError(:final error) => Center(
          child: Text(
            error is Failure ? 'No se pudieron leer los hosts: ${error.message}' : 'No se pudieron leer los hosts',
            style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Future<void> _showActions(BuildContext context, Host host, Color color) async {
    final open = [
      for (final session in ref.read(openSessionsProvider))
        if (session.hostId == host.id) session.id,
    ];
    final action = await showHostActions(context, host, color, openSessions: open.length);
    if (action == null || !context.mounted) return;
    switch (action) {
      case HostAction.connect:
        return openTerminal(context, ref, host.id);
      case HostAction.newSession:
        await context.push('/terminal/${ref.read(openSessionsProvider.notifier).open(host.id)}');
        return;
      case HostAction.closeSessions:
        for (final id in open) {
          ref.read(openSessionsProvider.notifier).close(id);
        }
        return;
      case HostAction.files:
        await context.push('/files/${host.id}');
        return;
      case HostAction.edit:
        await context.push('/hosts/${host.id}');
        return;
      case HostAction.copyAddress:
        await Clipboard.setData(ClipboardData(text: hostTarget(host)));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dirección copiada')));
        }
        return;
      case HostAction.delete:
        final confirmed = await _confirmDelete(context, host);
        if (!confirmed) return;
        final failure = await ref.read(hostsViewModelProvider.notifier).delete(host.id);
        if (failure != null && context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('No se pudo eliminar: ${failure.message}')));
        }
    }
  }

  Future<bool> _confirmDelete(BuildContext context, Host host) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Eliminar ${host.alias}?'),
        content: Text('Se borra el host de este dispositivo.', style: ShellyText.bodySmall),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: ShellyColors.danger),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }
}

class _EmptyHosts extends StatelessWidget {
  const _EmptyHosts();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Todavía no hay hosts', style: ShellyText.title.copyWith(color: ShellyColors.ink)),
            const SizedBox(height: 8),
            Text(
              'Agrega un servidor para conectarte por SSH.',
              textAlign: TextAlign.center,
              style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkMuted),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: () => context.push('/hosts/new'), child: const Text('Nuevo host')),
          ],
        ),
      ),
    );
  }
}

/// Goes back to the host's open session, or starts one.
Future<void> _openSerial(BuildContext context, WidgetRef ref) async {
  final devices = await ref.read(serialPortsProvider).list();
  if (!context.mounted) return;
  if (devices.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No hay adaptadores serial conectados')));
    return;
  }
  final device = devices.length == 1
      ? devices.single
      : (await showChoiceSheet<SerialDevice>(
          context,
          title: 'Adaptador',
          choices: [for (final d in devices) (value: d, label: d.name, detail: d.id, selected: false)],
        ))?.value;
  if (device == null || !context.mounted) return;
  final baud = await showChoiceSheet<int>(
    context,
    title: 'Velocidad',
    choices: [
      for (final rate in serialBaudRates) (value: rate, label: '$rate baudios', detail: null, selected: rate == 115200),
    ],
  );
  if (baud == null || !context.mounted) return;
  await openTerminal(context, ref, serialHostId(device.id, baud.value));
}

Future<void> openTerminal(BuildContext context, WidgetRef ref, String hostId) {
  final sessions = ref.read(openSessionsProvider.notifier);
  return context.push('/terminal/${sessions.latestFor(hostId) ?? sessions.open(hostId)}');
}

class _SyncPill extends ConsumerWidget {
  const _SyncPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(syncControllerProvider).value?.settings;
    final where = switch (settings?.target) {
      FolderTarget() => 'Carpeta',
      GitTarget() => 'Git',
      null => null,
    };
    final (label, dot) = switch ((where, settings?.lastSync)) {
      (null, _) => ('Sin sincronizar', ShellyColors.inkMuted),
      (final where?, null) => ('Pendiente · $where', ShellyColors.accent),
      (final where?, _) => ('Sincronizado · $where', ShellyColors.success),
    };
    return Material(
      color: ShellyColors.surface,
      shape: const StadiumBorder(side: BorderSide(color: ShellyColors.border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => context.push('/settings/sync'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dot,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: dot, blurRadius: 8)],
                  ),
                ),
                const SizedBox(width: 6),
                Text(label, style: ShellyText.caption.copyWith(color: ShellyColors.inkSecondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
