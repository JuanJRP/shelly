import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/failure.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/screen_page.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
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

const _groupColors = [ShellyColors.accent, ShellyColors.groupTeal];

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
    final openHosts = {for (final s in sessions) s.hostId};
    final aliases = {
      for (final section in sections.value ?? const <HostSection>[])
        for (final host in section.hosts) host.id: host.alias,
    };
    return ScreenPage(
      title: 'Hosts',
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (defaultTargetPlatform != TargetPlatform.iOS && defaultTargetPlatform != TargetPlatform.windows) ...[
            IconButton(
              tooltip: 'Serial USB',
              icon: const Icon(Icons.usb, color: ShellyColors.inkSecondary),
              onPressed: () => _openSerial(context, ref),
            ),
            IconButton(
              tooltip: 'Shell local',
              icon: const Icon(Icons.terminal, color: ShellyColors.inkSecondary),
              onPressed: () => openTerminal(context, ref, localShellHostId),
            ),
          ],
          IconButton(
            tooltip: 'Importar hosts',
            icon: const Icon(Icons.file_download_outlined, color: ShellyColors.inkSecondary),
            onPressed: () => showImportHosts(context),
          ),
          IconButton(
            tooltip: 'Nuevo host',
            icon: const Icon(Icons.add, color: ShellyColors.accent),
            onPressed: () => context.push('/hosts/new'),
          ),
        ],
      ),
      child: switch (sections) {
        AsyncData(value: final sections) when sections.isEmpty => const _EmptyHosts(),
        AsyncData(value: final all) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Buscar hosts',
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
            if (sessions.isNotEmpty) ...[_OpenSessionsBanner(sessions: sessions), const SizedBox(height: 8)],
            for (final (i, section) in filterHostSections(all, query: _search.text, tag: _tag).indexed) ...[
              GestureDetector(
                onLongPress: section.group == null ? null : () => showGroupEditor(context, ref, section.group!),
                child: SectionHeader(section.group?.name ?? 'Sin grupo', trailing: '${section.hosts.length}'),
              ),
              ShellyCard(
                children: [
                  for (final host in section.hosts)
                    HostTile(
                      host: host,
                      color: _groupColors[i % _groupColors.length],
                      open: openHosts.contains(host.id),
                      via: aliases[host.jumpHostId],
                      onTap: () => openTerminal(context, ref, host.id),
                      onLongPress: () => _showActions(context, host, _groupColors[i % _groupColors.length]),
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
    final action = await showHostActions(context, host, color);
    if (action == null || !context.mounted) return;
    if (action == HostAction.connect) return openTerminal(context, ref, host.id);
    if (action != HostAction.delete) {
      await context.push('/hosts/${host.id}');
      return;
    }
    final confirmed = await _confirmDelete(context, host);
    if (!confirmed) return;
    final failure = await ref.read(hostsViewModelProvider.notifier).delete(host.id);
    if (failure != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo eliminar: ${failure.message}')));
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

class _OpenSessionsBanner extends StatelessWidget {
  const _OpenSessionsBanner({required this.sessions});

  final List<OpenSession> sessions;

  @override
  Widget build(BuildContext context) {
    final count = sessions.length;
    return ShellyCard(
      children: [
        ListTile(
          leading: const Icon(Icons.terminal, color: ShellyColors.success),
          title: Text(
            count == 1 ? '1 sesión abierta' : '$count sesiones abiertas',
            style: ShellyText.body.copyWith(color: ShellyColors.ink),
          ),
          subtitle: Text(
            sessions.map((s) => s.title).where((t) => t.isNotEmpty).join(', '),
            overflow: TextOverflow.ellipsis,
            style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
          ),
          trailing: const Icon(Icons.chevron_right, color: ShellyColors.inkMuted),
          onTap: () => context.push('/terminal/${sessions.last.id}'),
        ),
      ],
    );
  }
}
