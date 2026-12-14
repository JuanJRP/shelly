import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/accent_card.dart';
import '../../../../shared/presentation/widgets/choice_sheet.dart';
import '../../../../shared/presentation/widgets/screen_page.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../application/language_providers.dart';
import '../../domain/app_language.dart';
import '../../../security/application/security_providers.dart';
import '../../../security/domain/entities/security_settings.dart';
import '../../../sync/application/sync_providers.dart';
import '../../../terminal/application/terminal_settings_providers.dart';
import '../../../terminal/domain/terminal_settings.dart';
import '../../../updates/application/updates_providers.dart';
import '../../../../shared/presentation/widgets/update_dialog.dart';
import '../../../../core/i18n.dart';

// Each language is named in itself, so it can be found whatever the current one is.
String _languageLabel(AppLanguage language) => switch (language) {
  AppLanguage.system => tr('Idioma del dispositivo'),
  AppLanguage.spanish => 'Español',
  AppLanguage.english => 'English',
};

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
      title: tr('Ajustes'),
      child: settings == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                const SizedBox(height: 8),
                _SyncCard(
                  detail: describeLastSync(
                    ref.watch(syncControllerProvider).value?.settings,
                    ref.read(clockProvider)(),
                  ),
                  onTap: () => context.push('/settings/sync'),
                ),
                const SizedBox(height: 16),
                ShellyCard(
                  children: [
                    _Row(label: tr('Snippets'), value: '', onTap: () => context.push('/settings/snippets')),
                    _Row(
                      label: tr('Idioma'),
                      value: _languageLabel(ref.watch(appLanguageProvider)),
                      opensSheet: true,
                      onTap: () async {
                        final current = ref.read(appLanguageProvider);
                        final picked = await showChoiceSheet<AppLanguage>(
                          context,
                          title: tr('Idioma'),
                          choices: [
                            for (final language in AppLanguage.values)
                              (
                                value: language,
                                label: _languageLabel(language),
                                detail: null,
                                selected: language == current,
                              ),
                          ],
                        );
                        if (picked != null) ref.read(appLanguageProvider.notifier).change(picked.value);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SectionHeader(tr('Seguridad')),
                ShellyCard(
                  children: [
                    _Toggle(
                      label: tr('Desbloquear con huella'),
                      detail: biometricAvailable ? null : tr('No hay huella configurada en el teléfono'),
                      value: settings.biometricUnlock && biometricAvailable,
                      onChanged: biometricAvailable
                          ? (on) async {
                              if (on &&
                                  !await ref
                                      .read(biometricAuthProvider)
                                      .authenticate(tr('Activar desbloqueo con huella'))) {
                                return;
                              }
                              await controller.change(settings.copyWith(biometricUnlock: on));
                            }
                          : null,
                    ),
                    _Row(
                      label: tr('Bloqueo automático'),
                      value: settings.autoLock.label,
                      opensSheet: true,
                      onTap: () async {
                        final picked = await showChoiceSheet<AutoLock>(
                          context,
                          title: tr('Bloqueo automático'),
                          choices: [
                            for (final option in AutoLock.values)
                              (value: option, label: option.label, detail: null, selected: option == settings.autoLock),
                          ],
                        );
                        if (picked != null) await controller.change(settings.copyWith(autoLock: picked.value));
                      },
                    ),
                    _Toggle(
                      label: tr('Ocultar en apps recientes'),
                      value: settings.hideInRecents,
                      onChanged: (on) => controller.change(settings.copyWith(hideInRecents: on)),
                    ),
                    _Row(label: tr('Cambiar PIN'), value: '', onTap: () => context.push('/settings/pin')),
                  ],
                ),
                const SizedBox(height: 16),
                SectionHeader(tr('Terminal')),
                ShellyCard(
                  children: [
                    _Row(
                      label: tr('Tema'),
                      value: terminal.theme.label,
                      opensSheet: true,
                      onTap: () async {
                        final picked = await showChoiceSheet<TerminalThemeId>(
                          context,
                          title: tr('Tema'),
                          choices: [
                            for (final theme in TerminalThemeId.values)
                              (value: theme, label: theme.label, detail: null, selected: theme == terminal.theme),
                          ],
                        );
                        if (picked != null) terminalSettings.change(theme: picked.value);
                      },
                    ),
                    _Row(
                      label: tr('Fuente'),
                      value: terminal.font.label,
                      opensSheet: true,
                      onTap: () async {
                        final picked = await showChoiceSheet<TerminalFont>(
                          context,
                          title: tr('Fuente'),
                          choices: [
                            for (final font in TerminalFont.values)
                              (value: font, label: font.label, detail: null, selected: font == terminal.font),
                          ],
                        );
                        if (picked != null) terminalSettings.change(font: picked.value);
                      },
                    ),
                    _Row(
                      label: tr('Tamaño'),
                      value: '${terminal.fontSize.toStringAsFixed(terminal.fontSize % 1 == 0 ? 0 : 1)} px',
                      opensSheet: true,
                      onTap: () async {
                        final picked = await showChoiceSheet<double>(
                          context,
                          title: tr('Tamaño de texto'),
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
                      label: tr('Barra de teclas'),
                      value: tr('{0} teclas', [terminal.keys.length]),
                      onTap: () => context.push('/settings/keys'),
                    ),
                    _Toggle(
                      label: tr('Vibrar al pulsar'),
                      value: terminal.haptics,
                      onChanged: (on) => terminalSettings.change(haptics: on),
                    ),
                    _Toggle(
                      label: tr('Sugerir comandos'),
                      detail: tr('Del historial de cada host y de los snippets, mientras escribes'),
                      value: terminal.suggestCommands,
                      onChanged: (on) => terminalSettings.change(suggestCommands: on),
                    ),
                    _Toggle(
                      label: tr('Registrar sesiones'),
                      detail: tr('Guarda la salida de cada sesión, cifrada, en este dispositivo'),
                      value: terminal.logSessions,
                      onChanged: (on) => terminalSettings.change(logSessions: on),
                    ),
                    _Row(label: tr('Registros guardados'), value: '', onTap: () => context.push('/settings/logs')),
                  ],
                ),
                const SizedBox(height: 16),
                SectionHeader(tr('Actualizaciones')),
                ShellyCard(
                  children: [
                    _Toggle(
                      label: tr('Buscar al abrir'),
                      detail: tr('Una vez al día, en los releases de GitHub'),
                      value: ref.watch(updatesProvider).value?.checkOnStart ?? true,
                      onChanged: (on) => ref.read(updatesProvider.notifier).setCheckOnStart(on),
                    ),
                    _Row(
                      label: tr('Buscar actualización'),
                      value: switch (ref.watch(appVersionProvider).value) {
                        final version? => 'v$version',
                        null => '',
                      },
                      onTap: () => _checkForUpdate(context, ref),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SectionHeader(tr('Acerca de')),
                ShellyCard(
                  children: [
                    _Row(label: tr('Creado por'), value: 'JuanJRP', onTap: () => _open('https://github.com/JuanJRP')),
                    _Row(
                      label: tr('Código fuente'),
                      value: 'GitHub',
                      onTap: () => _open('https://github.com/JuanJRP/shelly'),
                    ),
                    _Row(
                      label: tr('Licencias'),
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
  messenger.showSnackBar(SnackBar(content: Text(tr('Buscando actualización…'))));
  try {
    final release = await ref.read(updatesProvider.notifier).check();
    messenger.hideCurrentSnackBar();
    if (release == null) {
      messenger.showSnackBar(SnackBar(content: Text(tr('Tienes la última versión'))));
    } else if (context.mounted) {
      await showUpdateDialog(context, release);
    }
  } on Object catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(tr('No se pudo buscar: {0}', [e]))));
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
  const _Row({required this.label, required this.value, required this.onTap, this.opensSheet = false});

  final String label;
  final String value;
  final bool opensSheet;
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
          Icon(opensSheet ? Icons.expand_more : Icons.chevron_right, color: ShellyColors.inkMuted),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _SyncCard extends StatelessWidget {
  const _SyncCard({required this.detail, required this.onTap});

  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AccentCard(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: ShellyColors.accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.cloud_upload_outlined, color: ShellyColors.accent, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Sincronización'),
                    style: ShellyText.body.copyWith(color: ShellyColors.ink, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 3),
                  Text(detail, style: ShellyText.caption.copyWith(color: const Color(0xFFB8BDC5))),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: ShellyColors.inkMuted),
          ],
        ),
      ),
    );
  }
}
