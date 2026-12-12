import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/failure.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/screen_page.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../domain/entities/host.dart';
import '../view_models/hosts_view_model.dart';
import '../widgets/host_actions_sheet.dart';
import '../widgets/host_tile.dart';

const _groupColors = [ShellyColors.accent, ShellyColors.groupTeal];

class HostsView extends ConsumerWidget {
  const HostsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(hostsViewModelProvider);
    return ScreenPage(
      title: 'Hosts',
      action: IconButton(
        tooltip: 'Nuevo host',
        icon: const Icon(Icons.add, color: ShellyColors.accent),
        onPressed: () => context.push('/hosts/new'),
      ),
      child: switch (sections) {
        AsyncData(value: final sections) when sections.isEmpty => const _EmptyHosts(),
        AsyncData(value: final sections) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            for (final (i, section) in sections.indexed) ...[
              SectionHeader(section.group?.name ?? 'Sin grupo', trailing: '${section.hosts.length}'),
              ShellyCard(
                children: [
                  for (final host in section.hosts)
                    HostTile(
                      host: host,
                      color: _groupColors[i % _groupColors.length],
                      onTap: () => context.push('/terminal/${host.id}'),
                      onLongPress: () => _showActions(context, ref, host, _groupColors[i % _groupColors.length]),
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

  Future<void> _showActions(BuildContext context, WidgetRef ref, Host host, Color color) async {
    final action = await showHostActions(context, host, color);
    if (action == null || !context.mounted) return;
    if (action != HostAction.delete) {
      await context.push(action == HostAction.connect ? '/terminal/${host.id}' : '/hosts/${host.id}');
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
