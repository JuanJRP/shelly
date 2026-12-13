import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/choice_sheet.dart';
import '../../../../shared/presentation/widgets/screen_page.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../../security/application/security_providers.dart';
import '../../../security/domain/entities/security_settings.dart';
import '../../../sync/application/sync_providers.dart';
import '../../../terminal/application/terminal_settings_providers.dart';
import '../../../terminal/domain/terminal_settings.dart';
import '../../../updates/application/updates_providers.dart';
import '../../../../shared/presentation/widgets/update_snack_bar.dart';

final _biometricAvailableProvider = FutureProvider.autoDispose((ref) => ref.watch(biometricAuthProvider).isAvailable());

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(securitySettingsProvider).value;
    final biometricAvailable = ref.watch(_biometricAvailableProvider).value ?? false;
    final controller = ref.read(securitySettingsProvider.notifier);
    final terminal = ref.watch(terminalSettingsProvider);
    final terminalSettings = ref.read(terminalSettingsProvider.notifier);

    return ScreenPage(
      title: 'Ajustes',
      child: settings == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                const SizedBox(height: 8),
                ShellyCard(
                  children: [
                    ListTile(
                      minTileHeight: 64,
                      leading: const Icon(Icons.sync, color: ShellyColors.accent),
                      title: Text('Sincronización', style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                      subtitle: Text(
                        describeLastSync(ref.watch(syncControllerProvider).value?.settings, ref.read(clockProvider)()),
                        style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
                      ),
                      trailing: const Icon(Icons.chevron_right, color: ShellyColors.inkMuted),
                      onTap: () => context.push('/settings/sync'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const SectionHeader('Seguridad'),
                ShellyCard(
                  children: [
                    _Toggle(
                      label: 'Desbloquear con huella',
                      detail: biometricAvailable ? null : 'No hay huella configurada en el teléfono',
                      value: settings.biometricUnlock && biometricAvailable,
                      onChanged: biometricAvailable
                          ? (on) async {
                              if (on &&
                                  !await ref
                                      .read(biometricAuthProvider)
                                      .authenticate('Activar desbloqueo con huella')) {
                                return;
                              }
                              await controller.change(settings.copyWith(biometricUnlock: on));
                            }
                          : null,
                    ),
                    _Row(
                      label: 'Bloqueo automático',
                      value: settings.autoLock.label,
                      onTap: () async {
                        final picked = await showChoiceSheet<AutoLock>(
                          context,
                          title: 'Bloqueo automático',
                          choices: [
                            for (final option in AutoLock.values)
                              (value: option, label: option.label, detail: null, selected: option == settings.autoLock),
                          ],
                        );
                        if (picked != null) await controller.change(settings.copyWith(autoLock: picked.value));
                      },
                    ),
                    _Toggle(
                      label: 'Ocultar en apps recientes',
                      value: settings.hideInRecents,
                      onChanged: (on) => controller.change(settings.copyWith(hideInRecents: on)),
                    ),
                    _Row(label: 'Cambiar PIN', value: '', onTap: () => context.push('/settings/pin')),
                  ],
                ),
                const SizedBox(height: 16),
                const SectionHeader('Terminal'),
                ShellyCard(
                  children: [
                    _Row(
                      label: 'Tema',
                      value: terminal.theme.label,
                      onTap: () async {
                        final picked = await showChoiceSheet<TerminalThemeId>(
                          context,
                          title: 'Tema',
                          choices: [
                            for (final theme in TerminalThemeId.values)
                              (value: theme, label: theme.label, detail: null, selected: theme == terminal.theme),
                          ],
                        );
                        if (picked != null) terminalSettings.change(theme: picked.value);
                      },
                    ),
                    _Row(
                      label: 'Fuente',
                      value: terminal.font.label,
                      onTap: () async {
                        final picked = await showChoiceSheet<TerminalFont>(
                          context,
                          title: 'Fuente',
                          choices: [
                            for (final font in TerminalFont.values)
                              (value: font, label: font.label, detail: null, selected: font == terminal.font),
                          ],
                        );
                        if (picked != null) terminalSettings.change(font: picked.value);
                      },
                    ),
                    _Row(
                      label: 'Tamaño',
                      value: '${terminal.fontSize.toStringAsFixed(terminal.fontSize % 1 == 0 ? 0 : 1)} px',
                      onTap: () async {
                        final picked = await showChoiceSheet<double>(
                          context,
                          title: 'Tamaño de texto',
                          choices: [
                            for (var size = 10.0; size <= 20; size += 1)
                              (
                                value: size,
                                label: '${size.toInt()} px',
                                detail: null,
                                selected: size == terminal.fontSize,
                              ),
                          ],
                        );
                        if (picked != null) terminalSettings.change(fontSize: picked.value);
                      },
                    ),
                    _Row(
                      label: 'Barra de teclas',
                      value: '${terminal.keys.length} teclas',
                      onTap: () => context.push('/settings/keys'),
                    ),
                    _Toggle(
                      label: 'Vibrar al pulsar',
                      value: terminal.haptics,
                      onChanged: (on) => terminalSettings.change(haptics: on),
                    ),
                    _Toggle(
                      label: 'Sugerir comandos',
                      detail: 'Del historial de cada host y de los snippets, mientras escribes',
                      value: terminal.suggestCommands,
                      onChanged: (on) => terminalSettings.change(suggestCommands: on),
                    ),
                    _Toggle(
                      label: 'Registrar sesiones',
                      detail: 'Guarda la salida de cada sesión, cifrada, en este dispositivo',
                      value: terminal.logSessions,
                      onChanged: (on) => terminalSettings.change(logSessions: on),
                    ),
                    _Row(label: 'Registros guardados', value: '', onTap: () => context.push('/settings/logs')),
                  ],
                ),
                const SizedBox(height: 16),
                const SectionHeader('Actualizaciones'),
                ShellyCard(
                  children: [
                    _Toggle(
                      label: 'Buscar al abrir',
                      detail: 'Una vez al día, en los releases de GitHub',
                      value: ref.watch(updatesProvider).value?.checkOnStart ?? true,
                      onChanged: (on) => ref.read(updatesProvider.notifier).setCheckOnStart(on),
                    ),
                    _Row(
                      label: 'Buscar actualización',
                      value: switch (ref.watch(appVersionProvider).value) {
                        final version? => 'v$version',
                        null => '',
                      },
                      onTap: () => _checkForUpdate(context, ref),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const SectionHeader('Acerca de'),
                ShellyCard(
                  children: [
                    _Row(label: 'Creado por', value: 'JuanJRP', onTap: () => _open('https://github.com/JuanJRP')),
                    _Row(
                      label: 'Código fuente',
                      value: 'GitHub',
                      onTap: () => _open('https://github.com/JuanJRP/shelly'),
                    ),
                    _Row(
                      label: 'Licencias',
                      value: '',
                      onTap: () => showLicensePage(context: context, applicationName: 'Shelly'),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

Future<void> _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

Future<void> _checkForUpdate(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('Buscando actualización…')));
  try {
    final release = await ref.read(updatesProvider.notifier).check();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        release == null
            ? const SnackBar(content: Text('Tienes la última versión'))
            : updateSnackBar(release.version, release.download),
      );
  } on Object catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('No se pudo buscar: $e')));
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.label, required this.value, required this.onChanged, this.detail});

  final String label;
  final String? detail;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      title: Text(label, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
      subtitle: detail == null ? null : Text(detail!, style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted)),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 52,
      title: Text(label, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkMuted)),
          const Icon(Icons.chevron_right, color: ShellyColors.inkMuted),
        ],
      ),
      onTap: onTap,
    );
  }
}
