import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/screen_page.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../../keys/application/keys_providers.dart';
import '../../../keys/domain/entities/ssh_key.dart';
import '../../../security/application/security_providers.dart';
import '../../application/sync_providers.dart';
import '../../application/sync_service.dart';
import '../../domain/sync.dart';

final _historyProvider = FutureProvider.autoDispose<List<SyncVersion>>((ref) async {
  ref.watch(syncControllerProvider.select((status) => status.value?.settings?.lastSync));
  return switch (await ref.read(syncControllerProvider.notifier).history()) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
});

String _describeTime(DateTime time, DateTime now) {
  final hour = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(time.year, time.month, time.day);
  return switch (today.difference(day).inDays) {
    0 => 'Hoy, $hour',
    1 => 'Ayer, $hour',
    _ => '${time.day}/${time.month}/${time.year}, $hour',
  };
}

class SyncView extends ConsumerWidget {
  const SyncView({super.key});

  Future<void> _chooseFolder(BuildContext context, WidgetRef ref) async {
    ref.read(appLockProvider.notifier).allowNextExit();
    final folder = await ref.read(syncFolderAccessProvider).pick();
    if (folder == null || !context.mounted) return;
    await _connect(context, ref, folder);
  }

  Future<void> _chooseGit(BuildContext context, WidgetRef ref) async {
    final keys = switch (await ref.read(sshKeyRepositoryProvider).getAll()) {
      Ok(:final value) => value,
      Err() => const <SshKey>[],
    };
    if (!context.mounted) return;
    if (keys.isEmpty) {
      _report(context, const ValidationFailure('Primero genera o importa una clave en Claves'));
      return;
    }
    final target = await showDialog<GitTarget>(
      context: context,
      builder: (_) => _GitSetupDialog(keys: keys),
    );
    if (target == null || !context.mounted) return;
    await _connect(context, ref, target);
  }

  Future<void> _connect(BuildContext context, WidgetRef ref, SyncTarget target) async {
    final controller = ref.read(syncControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Comprobando…'), duration: Duration(seconds: 30)));
    final hasVault = await ref.read(syncServiceProvider).targetHasVault(target);
    messenger.hideCurrentSnackBar();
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
          ? 'Ya hay un vault de Shelly ahí. Escribe la contraseña con la que se creó.'
          : 'Cifra lo que se sincroniza. Sin ella nadie puede leer el archivo, y no se puede recuperar.',
      confirm: !joining,
      submit: (password, _) => controller.enable(target, password),
    );
  }

  Future<void> _restore(BuildContext context, WidgetRef ref, SyncVersion version) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restaurar versión'),
        content: Text(
          'Hosts, claves y snippets vuelven a como estaban el ${_describeTime(version.time, DateTime.now()).toLowerCase()}, '
          'en todos los dispositivos. Lo de después se borra.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Restaurar')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final failure = await ref.read(syncControllerProvider.notifier).restore(version);
    if (context.mounted) _report(context, failure ?? const ValidationFailure('Versión restaurada'));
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
    final dot = switch ((settings, error, syncing)) {
      (null, _, _) => ShellyColors.inkMuted,
      (_, _, true) => ShellyColors.accent,
      (_, _?, _) => ShellyColors.danger,
      _ => ShellyColors.success,
    };

    // Opens above the home shell, so it brings its own Scaffold for Material text styles and the bottom inset.
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        top: false,
        child: ScreenPage(
          title: 'Sincronización',
          back: 'Ajustes',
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
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: dot,
                                      boxShadow: [BoxShadow(color: dot, blurRadius: 10)],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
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
                                          style: ShellyText.body.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: error != null && settings != null
                                                ? ShellyColors.danger
                                                : ShellyColors.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          error?.message ?? describeLastSync(settings, ref.read(clockProvider)()),
                                          style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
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
                                  OutlinedButton(
                                    onPressed: syncing ? null : controller.sync,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: ShellyColors.ink,
                                      side: const BorderSide(color: Color(0xFF3A404A)),
                                      minimumSize: const Size(44, 44),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                    child: const Text('Sincronizar ahora'),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const SectionHeader('Dónde se guarda'),
                    ShellyCard(
                      children: [
                        const _Backend(name: 'Google Drive', detail: 'Próximamente', selected: false),
                        _Backend(
                          name: 'Carpeta local',
                          detail: settings?.target is FolderTarget
                              ? settings!.target.label
                              : 'Para Syncthing u otra app',
                          selected: settings?.target is FolderTarget,
                          onTap: settings == null && !syncing ? () => _chooseFolder(context, ref) : null,
                        ),
                        _Backend(
                          name: 'Repositorio Git',
                          detail: settings?.target is GitTarget ? settings!.target.label : 'Privado, por SSH',
                          selected: settings?.target is GitTarget,
                          onTap: settings == null && !syncing ? () => _chooseGit(context, ref) : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ShellyCard(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.lock_outline, size: 20, color: ShellyColors.accent),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Cifrado en el móvil con tu contraseña maestra. El almacenamiento solo ve un archivo ilegible.',
                                  style: ShellyText.bodySmall.copyWith(fontSize: 13, color: ShellyColors.inkSecondary),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (settings?.target is GitTarget) ...[
                      const SizedBox(height: 16),
                      const SectionHeader('Historial'),
                      _History(onRestore: (version) => _restore(context, ref, version)),
                    ],
                    if (settings != null) ...[
                      const SizedBox(height: 16),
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
                              'Los datos se quedan aquí y en el almacenamiento',
                              style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
                            ),
                            onTap: controller.disable,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

class _Backend extends StatelessWidget {
  const _Backend({required this.name, required this.detail, required this.selected, this.onTap});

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
      minTileHeight: 56,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      horizontalTitleGap: 12,
      leading: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: selected
              ? Border.all(color: ShellyColors.accent, width: 6)
              : Border.all(color: const Color(0xFF4A515C), width: 2),
        ),
      ),
      title: Text(
        name,
        style: ShellyText.bodySmall.copyWith(
          fontWeight: FontWeight.w500,
          color: enabled ? ShellyColors.ink : ShellyColors.inkMuted,
        ),
      ),
      subtitle: Text(detail, style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted)),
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

class _GitSetupDialog extends StatefulWidget {
  const _GitSetupDialog({required this.keys});

  final List<SshKey> keys;

  @override
  State<_GitSetupDialog> createState() => _GitSetupDialogState();
}

class _GitSetupDialogState extends State<_GitSetupDialog> {
  final _url = TextEditingController();
  late SshKey _key = widget.keys.first;
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  void _submit() {
    if (parseGitUrl(_url.text) == null) {
      setState(() => _error = 'Usa la URL SSH, p. ej. git@github.com:usuario/vault.git');
      return;
    }
    Navigator.pop(context, GitTarget(url: _url.text.trim(), keyId: _key.id));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Repositorio Git'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Usa un repositorio privado. Añade la clave pública como clave de despliegue con permiso de escritura.',
              style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _url,
              autofocus: true,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(hintText: 'git@github.com:usuario/vault.git', errorText: _error),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SshKey>(
              initialValue: _key,
              items: [for (final key in widget.keys) DropdownMenuItem(value: key, child: Text(key.name))],
              onChanged: (key) => setState(() => _key = key ?? _key),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: _key.publicKey));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Clave pública copiada')));
                }
              },
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Copiar clave pública'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _submit, child: const Text('Continuar')),
      ],
    );
  }
}

class _History extends ConsumerWidget {
  const _History({required this.onRestore});

  final ValueChanged<SyncVersion> onRestore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(_historyProvider);
    final now = DateTime.now();
    return ShellyCard(
      children: switch (history) {
        AsyncData(value: final versions) when versions.isEmpty => [
          ListTile(
            title: Text('Sin versiones', style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkMuted)),
          ),
        ],
        AsyncData(value: final versions) => [
          for (final (index, version) in versions.indexed)
            ListTile(
              title: Text(_describeTime(version.time, now), style: ShellyText.body.copyWith(color: ShellyColors.ink)),
              subtitle: index == 0
                  ? Text('Actual', style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted))
                  : null,
              trailing: index == 0
                  ? null
                  : TextButton(onPressed: () => onRestore(version), child: const Text('Restaurar')),
            ),
        ],
        AsyncError(:final error) => [
          ListTile(
            title: Text(
              error is Failure ? error.message : 'No se pudo leer el historial',
              style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger),
            ),
          ),
        ],
        _ => [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      },
    );
  }
}
