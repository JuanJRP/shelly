import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/screen_page.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../../hosts/domain/entities/host.dart';
import '../view_models/files_view_model.dart';
import '../../../../core/i18n.dart';

/// Picks the host whose files to open over SFTP.
class FilesView extends ConsumerWidget {
  const FilesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(filesViewModelProvider).value ?? const [];
    return ScreenPage(
      title: tr('Archivos'),
      child: sections.isEmpty
          ? Center(
              child: Text(
                tr('Añade un host para ver sus archivos por SFTP.'),
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                for (final section in sections) ...[
                  SectionHeader(section.group?.name ?? tr('Sin grupo')),
                  ShellyCard(
                    children: [
                      for (final host in section.hosts)
                        ListTile(
                          leading: const Icon(Icons.folder_outlined, color: ShellyColors.inkSecondary),
                          title: Text(host.alias, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                          subtitle: Text(
                            hostTarget(host),
                            style: ShellyText.data.copyWith(color: ShellyColors.inkMuted),
                          ),
                          onTap: () => context.push('/files/${host.id}'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
    );
  }
}
