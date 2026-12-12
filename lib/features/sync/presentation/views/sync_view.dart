import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/screen_page.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../../security/application/security_providers.dart';
import '../../application/sync_providers.dart';
import '../../application/sync_service.dart';

class SyncView extends ConsumerWidget {
  const SyncView({super.key});

  Future<void> _chooseFolder(BuildContext context, WidgetRef ref) async {
    ref.read(appLockProvider.notifier).allowNextExit();
    final folder = await ref.read(syncFolderAccessProvider).pick();
    if (folder == null || !context.mounted) return;
    final controller = ref.read(syncControllerProvider.notifier);
    final hasVault = await ref.read(syncServiceProvider).folderHasVault(folder);
    if (!context.mounted) return;
    final joining = switch (hasVault) {
      Ok(:final value) => value,
      Err(:final failure) => _report(context, failure),
    };
    if (joining == null) return;
    await showPasswordDialog(
      context,
      title: joining ? 'Contraseña maestra' : 'Crea la contraseña maestra',
      message: joining
          ? 'Esta carpeta ya tiene un vault de Shelly. Escribe la contraseña con la que se creó.'
          : 'Cifra lo que se sincroniza. Sin ella nadie puede leer el archivo, y no se puede recuperar.',
      confirm: !joining,
      submit: (password, _) => controller.enable(folder, password),
    );
  }

  bool? _report(BuildContext context, Failure failure) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncControllerProvider).value;
    final controller = ref.read(syncControllerProvider.notifier);
    final settings = status?.settings;
    final error = status?.error;
    final syncing = status?.syncing ?? false;

    return ScreenPage(
      title: 'Sincronización',
      child: status == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                ShellyCard(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            switch ((settings, error, syncing)) {
                              (null, _, _) => 'Sin activar',
                              (_, _, true) => 'Sincronizando',
                              (_, _?, _) => 'Error al sincronizar',
                              _ => 'Al día',
                            },
                            style: ShellyText.title.copyWith(
                              color: error != null && settings != null ? ShellyColors.danger : ShellyColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            error?.message ?? describeLastSync(settings, ref.read(clockProvider)()),
                            style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkMuted),
                          ),
                          if (settings != null) ...[
                            const SizedBox(height: 14),
                            if (error is PasswordChangedFailure)
                              FilledButton(
                                onPressed: () => showPasswordDialog(
                                  context,
                                  title: 'Contraseña maestra',
                                  message: 'Se cambió en otro dispositivo. Escribe la nueva.',
                                  confirm: false,
                                  submit: (password, _) => controller.unlockWithNewPassword(password),
                                ),
                                child: const Text('Escribir contraseña'),
                              )
                            else
                              FilledButton(
                                onPressed: syncing ? null : controller.sync,
                                child: const Text('Sincronizar ahora'),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SectionHeader('Dónde se guarda'),
                ShellyCard(
                  children: [
                    const _Backend(
                      icon: Icons.add_to_drive_outlined,
                      name: 'Google Drive',
                      detail: 'Próximamente',
                      selected: false,
                    ),
                    _Backend(
                      icon: Icons.folder_outlined,
                      name: 'Carpeta local',
                      detail: settings?.folder.name ?? 'Para Syncthing u otra app',
                      selected: settings != null,
                      onTap: settings == null && !syncing ? () => _chooseFolder(context, ref) : null,
                    ),
                    const _Backend(
                      icon: Icons.commit,
                      name: 'Repositorio Git',
                      detail: 'Próximamente',
                      selected: false,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lock_outline, size: 16, color: ShellyColors.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cifrado en el móvil con tu contraseña maestra. La carpeta solo ve un archivo ilegible.',
                        style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
                      ),
                    ),
                  ],
                ),
                if (settings != null) ...[
                  const SectionHeader('Contraseña'),
                  ShellyCard(
                    children: [
                      ListTile(
                        title: Text(
                          'Cambiar contraseña maestra',
                          style: ShellyText.body.copyWith(color: ShellyColors.ink),
                        ),
                        trailing: const Icon(Icons.chevron_right, color: ShellyColors.inkMuted),
                        onTap: () => showPasswordDialog(
                          context,
                          title: 'Nueva contraseña maestra',
                          message: 'Los otros dispositivos te la pedirán en su próxima sincronización.',
                          confirm: true,
                          submit: controller.changePassword,
                        ),
                      ),
                      ListTile(
                        title: Text(
                          'Desactivar en este móvil',
                          style: ShellyText.body.copyWith(color: ShellyColors.danger),
                        ),
                        subtitle: Text(
                          'Los datos se quedan aquí y en la carpeta',
                          style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
                        ),
                        onTap: controller.disable,
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

class _Backend extends StatelessWidget {
  const _Backend({required this.icon, required this.name, required this.detail, required this.selected, this.onTap});

  final IconData icon;
  final String name;
  final String detail;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null || selected;
    return ListTile(
      enabled: enabled,
      onTap: onTap,
      leading: Icon(icon, color: enabled ? ShellyColors.inkSecondary : ShellyColors.inkMuted),
      title: Text(name, style: ShellyText.body.copyWith(color: enabled ? ShellyColors.ink : ShellyColors.inkMuted)),
      subtitle: Text(detail, style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted)),
      trailing: selected ? const Icon(Icons.check_circle, color: ShellyColors.accent) : null,
    );
  }
}

/// Keeps the dialog open with the error under the field until [submit] succeeds.
Future<void> showPasswordDialog(
  BuildContext context, {
  required String title,
  required String message,
  required bool confirm,
  required Future<Failure?> Function(String password, String confirmation) submit,
}) => showDialog<void>(
  context: context,
  builder: (_) => _PasswordDialog(title: title, message: message, confirm: confirm, submit: submit),
);

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.title, required this.message, required this.confirm, required this.submit});

  final String title;
  final String message;
  final bool confirm;
  final Future<Failure?> Function(String password, String confirmation) submit;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.confirm && _password.text != _confirmation.text) {
      setState(() => _error = 'Las contraseñas no coinciden');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final failure = await widget.submit(_password.text, _confirmation.text);
    if (!mounted) return;
    if (failure == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = failure.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.message, style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary)),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            autofocus: true,
            obscureText: true,
            enabled: !_busy,
            decoration: InputDecoration(hintText: 'Al menos $minPasswordLength caracteres'),
            onSubmitted: widget.confirm ? null : (_) => _submit(),
          ),
          if (widget.confirm) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _confirmation,
              obscureText: true,
              enabled: !_busy,
              decoration: const InputDecoration(hintText: 'Repítela'),
              onSubmitted: (_) => _submit(),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: ShellyText.caption.copyWith(color: ShellyColors.danger)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Continuar'),
        ),
      ],
    );
  }
}
