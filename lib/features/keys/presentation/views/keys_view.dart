import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/choice_sheet.dart';
import '../../../../shared/presentation/widgets/screen_page.dart';
import '../../../../shared/presentation/widgets/shelly_card.dart';
import '../../../hosts/application/hosts_providers.dart';
import '../../../hosts/domain/entities/host.dart';
import '../../../terminal/application/open_sessions.dart';
import '../../application/use_cases/key_use_cases.dart';
import '../../../security/application/security_providers.dart';
import '../../domain/certificate.dart';
import '../../domain/entities/ssh_key.dart';
import '../../domain/services/authorized_keys.dart';
import '../view_models/keys_view_model.dart';
import '../widgets/generate_key_sheet.dart';

class KeysView extends ConsumerStatefulWidget {
  const KeysView({super.key});

  @override
  ConsumerState<KeysView> createState() => _KeysViewState();
}

class _KeysViewState extends ConsumerState<KeysView> {
  bool _showIdentities = false;

  void _snack(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(keysViewModelProvider);
    return ScreenPage(
      title: 'Claves',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: _Segments(
              showIdentities: _showIdentities,
              onChanged: (value) => setState(() => _showIdentities = value),
            ),
          ),
          Expanded(
            child: switch (overview) {
              AsyncData(:final value) => _showIdentities ? _identities(value) : _keys(value),
              AsyncError(:final error) => Center(
                child: Text(
                  error is Failure ? error.message : 'No se pudieron leer las claves',
                  style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger),
                ),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }

  Widget _keys(KeysOverview overview) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        if (overview.keys.isEmpty)
          _Empty(text: 'Genera una clave o importa una que ya tengas.')
        else
          ShellyCard(
            children: [
              for (final key in overview.keys)
                _KeyTile(
                  sshKey: key,
                  identities: overview.identitiesPerKey[key.id] ?? 0,
                  onTap: () => _keyActions(key),
                ),
            ],
          ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: FilledButton(onPressed: () => showGenerateKeySheet(context), child: const Text('Generar clave')),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () => context.push('/keys/import'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ShellyColors.ink,
                  side: const BorderSide(color: ShellyColors.border),
                  minimumSize: const Size(44, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Importar'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _identities(KeysOverview overview) {
    final keyNames = {for (final key in overview.keys) key.id: key.name};
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        if (overview.identities.isEmpty)
          _Empty(text: 'Una identidad junta un usuario con su clave o contraseña para reutilizarlo en varios hosts.')
        else
          ShellyCard(
            children: [
              for (final identity in overview.identities)
                ListTile(
                  minTileHeight: 60,
                  leading: Icon(
                    identity.keyId == null ? Icons.lock_outline : Icons.key_outlined,
                    color: ShellyColors.inkSecondary,
                  ),
                  title: Text(identity.name, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                  subtitle: Text(
                    [
                      identity.username,
                      ?keyNames[identity.keyId],
                      if (identity.password != null) 'contraseña guardada',
                    ].join(' · '),
                    style: ShellyText.data.copyWith(color: ShellyColors.inkMuted),
                  ),
                  trailing: Text(
                    _count(overview.hostsPerIdentity[identity.id] ?? 0, 'host', 'hosts'),
                    style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
                  ),
                  onTap: () => context.push('/keys/identities/${identity.id}'),
                ),
            ],
          ),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => context.push('/keys/identities/new'), child: const Text('Nueva identidad')),
      ],
    );
  }

  Future<void> _editCertificate(SshKey key) async {
    final controller = TextEditingController(text: key.certificate ?? '');
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Certificado de ${key.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pega el contenido del archivo *-cert.pub o ábrelo. Se ofrece antes que la clave sola al conectar.',
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
              ),
              TextField(
                controller: controller,
                minLines: 3,
                maxLines: 6,
                autocorrect: false,
                style: ShellyText.terminal.copyWith(color: ShellyColors.ink, fontSize: 12),
                decoration: const InputDecoration(hintText: 'ssh-ed25519-cert-v01@openssh.com AAAA...'),
              ),
              TextButton.icon(
                onPressed: () async {
                  ref.read(appLockProvider.notifier).allowNextExit();
                  if (await ref.read(textFilePickerProvider).pickText() case final picked?) controller.text = picked;
                },
                icon: const Icon(Icons.folder_open_outlined, size: 18),
                label: const Text('Abrir archivo'),
              ),
            ],
          ),
        ),
        actions: [
          if (key.certificate != null)
            TextButton(onPressed: () => Navigator.pop(context, ''), child: const Text('Quitar')),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Guardar')),
        ],
      ),
    );
    controller.dispose();
    if (text == null || !mounted) return;
    switch (await ref.read(keysViewModelProvider.notifier).setCertificate(key, text)) {
      case Ok():
        _snack(text.trim().isEmpty ? 'Certificado quitado' : 'Certificado guardado');
      case Err(:final failure):
        _snack(failure.message);
    }
  }

  /// Opens a session on the chosen host and types the install command; the user logs in as usual there.
  Future<void> _install(SshKey key) async {
    final hosts = switch (await ref.read(loadHostListProvider)()) {
      Ok(:final value) => [for (final section in value) ...section.hosts],
      Err() => const <Host>[],
    };
    if (!mounted) return;
    if (hosts.isEmpty) return _snack('Primero añade un host');
    final picked = await showChoiceSheet<Host>(
      context,
      title: 'Instalar ${key.name} en',
      choices: [for (final host in hosts) (value: host, label: host.alias, detail: hostTarget(host), selected: false)],
    );
    if (picked == null || !mounted) return;
    final session = ref
        .read(openSessionsProvider.notifier)
        .open(picked.value.id, command: authorizedKeysCommand(key.publicKey, key.name));
    await context.push('/terminal/$session');
  }

  Future<void> _keyActions(SshKey key) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(key.name, style: ShellyText.title.copyWith(color: ShellyColors.ink)),
              subtitle: Text(key.fingerprint, style: ShellyText.data.copyWith(color: ShellyColors.inkMuted)),
            ),
            const Divider(color: ShellyColors.divider),
            ListTile(
              leading: const Icon(Icons.copy, color: ShellyColors.ink),
              title: Text('Copiar clave pública', style: ShellyText.body.copyWith(color: ShellyColors.ink)),
              onTap: () => Navigator.pop(context, 'copy'),
            ),
            ListTile(
              leading: const Icon(Icons.upload_outlined, color: ShellyColors.ink),
              title: Text('Instalar en un servidor', style: ShellyText.body.copyWith(color: ShellyColors.ink)),
              subtitle: Text(
                'La añade a ~/.ssh/authorized_keys',
                style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
              ),
              onTap: () => Navigator.pop(context, 'install'),
            ),
            ListTile(
              leading: Icon(
                key.inAgent ? Icons.remove_circle_outline : Icons.add_circle_outline,
                color: ShellyColors.ink,
              ),
              title: Text(
                key.inAgent ? 'Quitar del agente SSH' : 'Añadir al agente SSH',
                style: ShellyText.body.copyWith(color: ShellyColors.ink),
              ),
              subtitle: Text(
                'Se ofrece al conectar y con agent forwarding',
                style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
              ),
              onTap: () => Navigator.pop(context, 'agent'),
            ),
            ListTile(
              leading: const Icon(Icons.verified_outlined, color: ShellyColors.ink),
              title: Text(
                key.certificate == null ? 'Añadir certificado' : 'Cambiar o quitar certificado',
                style: ShellyText.body.copyWith(color: ShellyColors.ink),
              ),
              subtitle: Text(
                'Certificado de usuario firmado por una CA (ssh-keygen -s)',
                style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
              ),
              onTap: () => Navigator.pop(context, 'certificate'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: ShellyColors.danger),
              title: Text('Eliminar', style: ShellyText.body.copyWith(color: ShellyColors.danger)),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'copy':
        await Clipboard.setData(ClipboardData(text: '${key.publicKey} ${key.name}'));
        if (mounted) _snack('Clave pública copiada');
      case 'install':
        await _install(key);
      case 'certificate':
        await _editCertificate(key);
      case 'agent':
        await ref.read(keysViewModelProvider.notifier).setInAgent(key, !key.inAgent);
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('¿Eliminar ${key.name}?'),
            content: Text(
              'La clave privada se borra de este dispositivo y no se puede recuperar.',
              style: ShellyText.bodySmall,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                style: TextButton.styleFrom(foregroundColor: ShellyColors.inkSecondary),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: ShellyColors.danger),
                child: const Text('Eliminar'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        final result = await ref.read(keysViewModelProvider.notifier).deleteKey(key.id);
        if (result case Err(:final failure) when mounted) _snack(failure.message);
    }
  }
}

String _count(int n, String one, String many) => n == 0 ? 'Sin uso' : '$n ${n == 1 ? one : many}';

class _KeyTile extends StatelessWidget {
  const _KeyTile({required this.sshKey, required this.identities, required this.onTap});

  final SshKey sshKey;
  final int identities;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(sshKey.name, style: ShellyText.body.copyWith(color: ShellyColors.ink)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: ShellyColors.accentTint, borderRadius: BorderRadius.circular(6)),
                  child: Text(
                    sshKey.type.label.toUpperCase(),
                    style: ShellyText.caption.copyWith(color: ShellyColors.accent, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(sshKey.fingerprint, style: ShellyText.data.copyWith(color: ShellyColors.inkMuted)),
            const SizedBox(height: 4),
            Text(
              [
                _count(identities, 'identidad', 'identidades'),
                if (sshKey.inAgent) 'en el agente SSH',
                if (sshKey.certificate case final certificate?) certificateSummary(sshKey.publicKey, certificate),
              ].join(' · '),
              style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments({required this.showIdentities, required this.onChanged});

  final bool showIdentities;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget segment(String label, bool value) {
      final active = showIdentities == value;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? ShellyColors.surfaceKey : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: ShellyText.bodySmall.copyWith(color: active ? ShellyColors.ink : ShellyColors.inkMuted),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ShellyColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ShellyColors.border),
      ),
      child: Row(children: [segment('Claves', false), segment('Identidades', true)]),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkMuted),
      ),
    );
  }
}
