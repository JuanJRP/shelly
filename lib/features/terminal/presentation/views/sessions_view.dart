import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:xterm/xterm.dart';

import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../../shared/presentation/widgets/screen_page.dart';
import '../../../hosts/application/hosts_providers.dart';
import '../../../vault/application/vault_providers.dart';
import '../../../hosts/domain/entities/host.dart';
import '../../application/open_sessions.dart';
import '../../application/recent_targets.dart';
import '../../domain/host_suggestions.dart';
import '../../domain/local_shell.dart';
import '../../domain/quick_connect.dart';
import '../view_models/terminal_view_model.dart';
import '../widgets/new_session.dart';
import '../../../../core/i18n.dart';

final _savedHostsProvider = FutureProvider<List<Host>>((ref) async {
  ref.watch(vaultRevisionProvider);
  return switch (await ref.watch(hostRepositoryProvider).getAll()) {
    Ok(:final value) => value,
    Err() => const <Host>[],
  };
});

class SessionsView extends ConsumerStatefulWidget {
  const SessionsView({super.key});

  @override
  ConsumerState<SessionsView> createState() => _SessionsViewState();
}

class _SessionsViewState extends ConsumerState<SessionsView> {
  final _target = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _target.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  Future<void> _connect([String? typed]) async {
    final text = (typed ?? _target.text).trim();
    if (text.isEmpty) return;
    final hosts = switch (await ref.read(hostRepositoryProvider).getAll()) {
      Ok(:final value) => value,
      Err() => const <Host>[],
    };
    final String hostId;
    if (hosts.where((h) => h.alias.toLowerCase() == text.toLowerCase()).firstOrNull case final saved?) {
      hostId = saved.id;
    } else if (parseQuickConnect(text) case final target?) {
      // A typed address that is already saved connects as that host, with its keys and settings.
      final saved = hosts
          .where(
            (h) =>
                h.address.value == target.address &&
                h.port.value == target.port &&
                (target.username == null || h.username == target.username),
          )
          .firstOrNull;
      hostId = saved?.id ?? quickHostId(target);
    } else {
      setState(() => _error = tr('Escribe usuario@host, con -p si el puerto no es el 22, o el alias de un host'));
      return;
    }
    if (!mounted) return;
    _target.clear();
    setState(() => _error = null);
    await ref.read(recentTargetsProvider.notifier).add(text);
    await _open(hostId);
  }

  Future<void> _open(String hostId) async {
    if (!mounted) return;
    await context.push('/terminal/${ref.read(openSessionsProvider.notifier).open(hostId)}');
  }

  Future<void> _closeAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('¿Cerrar todas las sesiones?')),
        content: Text(tr('Se desconectan los servidores abiertos.'), style: ShellyText.bodySmall),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Cancelar'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: ShellyColors.danger),
            child: Text(tr('Cerrar todas')),
          ),
        ],
      ),
    );
    if (confirmed ?? false) ref.read(openSessionsProvider.notifier).closeAll();
  }

  @override
  Widget build(BuildContext context) {
    final sessions = ref.watch(openSessionsProvider);
    return ScreenPage(
      title: tr('Sesiones'),
      action: sessions.isEmpty
          ? null
          : TextButton(
              onPressed: _closeAll,
              style: TextButton.styleFrom(foregroundColor: ShellyColors.danger),
              child: Text(tr('Cerrar todas')),
            ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          _QuickConnect(controller: _target, onConnect: _connect),
          for (final host in suggestHosts(ref.watch(_savedHostsProvider).value ?? const [], _target.text))
            // The page sits on the app's backdrop; ink needs a Material of its own to show over it.
            Material(
              type: MaterialType.transparency,
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.dns_outlined, size: 18, color: ShellyColors.inkMuted),
                title: Text(host.alias, style: ShellyText.bodySmall.copyWith(color: ShellyColors.ink)),
                subtitle: Text(hostTarget(host), style: ShellyText.data.copyWith(color: ShellyColors.inkMuted)),
                onTap: () {
                  _target.clear();
                  setState(() => _error = null);
                  _open(host.id);
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 12),
            child: Text(
              _error ?? tr('También acepta el alias de un host guardado.'),
              style: ShellyText.caption.copyWith(color: _error == null ? ShellyColors.inkMuted : ShellyColors.danger),
            ),
          ),
          if (ref.watch(recentTargetsProvider).value case final recent? when recent.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final target in recent)
                    InputChip(
                      avatar: const Icon(Icons.history, size: 16),
                      label: Text(target, style: ShellyText.data),
                      tooltip: tr('Conectar a {0}', [target]),
                      onPressed: () => _connect(target),
                      deleteButtonTooltipMessage: tr('Quitar {0}', [target]),
                      onDeleted: () => ref.read(recentTargetsProvider.notifier).remove(target),
                    ),
                ],
              ),
            ),
          if (localSessionsSupported)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.smartphone, size: 16),
                    label: Text(tr('Shell local')),
                    onPressed: () => _open(localShellHostId),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.usb, size: 16),
                    label: Text(tr('Serial USB')),
                    onPressed: () async {
                      if (await pickSerialHostId(context, ref) case final id?) await _open(id);
                    },
                  ),
                ],
              ),
            ),
          if (sessions.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Text(
                tr('No hay sesiones abiertas. Conecta desde Hosts o escribe un servidor arriba.'),
                textAlign: TextAlign.center,
                style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkMuted),
              ),
            ),
          for (final session in sessions) ...[
            _SessionCard(key: ValueKey(session.id), session: session),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _QuickConnect extends StatelessWidget {
  const _QuickConnect({required this.controller, required this.onConnect});

  final TextEditingController controller;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.fromLTRB(14, 0, 6, 0),
      decoration: BoxDecoration(
        color: ShellyColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ShellyColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.terminal, size: 18, color: ShellyColors.inkMuted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => onConnect(),
              style: ShellyText.terminal.copyWith(fontSize: 14, color: ShellyColors.ink),
              decoration: InputDecoration(
                hintText: tr('usuario@host -p 22'),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
              ),
            ),
          ),
          FilledButton(onPressed: onConnect, child: Text(tr('Conectar'))),
        ],
      ),
    );
  }
}

enum _CardAction { reconnect, duplicate, saveHost, close }

class _SessionCard extends ConsumerStatefulWidget {
  const _SessionCard({super.key, required this.session});

  final OpenSession session;

  @override
  ConsumerState<_SessionCard> createState() => _SessionCardState();
}

class _SessionCardState extends ConsumerState<_SessionCard> {
  static const _previewLines = 6;

  late final Terminal _terminal = ref.read(terminalViewModelProvider(widget.session.id).notifier).terminal;
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    _terminal.addListener(_changed);
  }

  @override
  void dispose() {
    _terminal.removeListener(_changed);
    _refresh?.cancel();
    super.dispose();
  }

  // Output can arrive thousands of times a second; the preview only needs a glance.
  void _changed() => _refresh ??= Timer(const Duration(milliseconds: 500), () {
    _refresh = null;
    if (mounted) setState(() {});
  });

  String _preview() {
    final lines = _terminal.buffer.lines;
    final text = <String>[];
    for (var i = lines.length - 1; i >= 0 && text.length < _previewLines; i--) {
      final line = lines[i].getText().trimRight();
      if (line.isEmpty && text.isEmpty) continue;
      text.add(line);
    }
    return text.reversed.join('\n');
  }

  /// Shows the session while it reconnects, so it can ask for a password or a new host key.
  Future<void> _reconnect() async {
    unawaited(context.push('/terminal/${widget.session.id}'));
    await ref.read(terminalViewModelProvider(widget.session.id).notifier).connect();
  }

  Future<void> _saveAsHost(QuickTarget target) async {
    final result = await ref.read(saveHostProvider)((
      alias: quickLabel(target),
      address: target.address,
      port: '${target.port}',
      username: target.username ?? '',
      groupId: null,
      identityId: null,
      startupCommand: '',
      tags: '',
      jumpHostId: null,
      proxy: '',
      agentForwarding: false,
      mosh: false,
      telnet: false,
      terminalTheme: null,
      terminalFont: null,
      encoding: null,
      environment: '',
    ));
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    switch (result) {
      case Ok(value: final host):
        ref.read(openSessionsProvider.notifier).reassign(widget.session.id, host.id);
        messenger.showSnackBar(
          SnackBar(
            content: Text(tr('{0} guardado en Hosts', [host.alias])),
            action: SnackBarAction(label: tr('Editar'), onPressed: () => context.push('/hosts/${host.id}')),
          ),
        );
      case Err(:final failure):
        messenger.showSnackBar(SnackBar(content: Text(tr('No se pudo guardar: {0}', [failure.message]))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final quick = parseQuickHostId(session.hostId);
    final title = session.title.isEmpty ? tr('Sesión') : session.title;
    final dot = switch (session.status) {
      SessionStatus.connected => ShellyColors.success,
      SessionStatus.connecting || SessionStatus.reconnecting => ShellyColors.accent,
      SessionStatus.disconnected => ShellyColors.danger,
    };
    void close() => ref.read(openSessionsProvider.notifier).close(session.id);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ShellyColors.border),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ShellyColors.surfaceRaised, ShellyColors.surfaceSunken],
        ),
        boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 20, offset: Offset(0, 8))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/terminal/${session.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 96,
                margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: ShellyColors.terminalBg, borderRadius: BorderRadius.circular(10)),
                child: ExcludeSemantics(
                  child: Text(
                    _preview(),
                    maxLines: _previewLines,
                    overflow: TextOverflow.clip,
                    softWrap: false,
                    style: ShellyText.data.copyWith(fontSize: 10, height: 1.45, color: ShellyColors.inkSecondary),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            overflow: TextOverflow.ellipsis,
                            style: ShellyText.body.copyWith(color: ShellyColors.ink, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                session.status.label,
                                style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (session.status == SessionStatus.disconnected)
                      IconButton(
                        tooltip: tr('Reconectar {0}', [title]),
                        onPressed: _reconnect,
                        icon: const Icon(Icons.refresh, color: ShellyColors.accent),
                      ),
                    PopupMenuButton<_CardAction>(
                      tooltip: tr('Opciones de {0}', [title]),
                      icon: const Icon(Icons.more_vert, color: ShellyColors.inkMuted),
                      onSelected: (action) => switch (action) {
                        _CardAction.reconnect => _reconnect(),
                        _CardAction.duplicate => context.push(
                          '/terminal/${ref.read(openSessionsProvider.notifier).open(session.hostId)}',
                        ),
                        _CardAction.saveHost => _saveAsHost(quick!),
                        _CardAction.close => close(),
                      },
                      itemBuilder: (_) => [
                        if (session.status == SessionStatus.disconnected)
                          PopupMenuItem(value: _CardAction.reconnect, child: Text(tr('Reconectar'))),
                        PopupMenuItem(value: _CardAction.duplicate, child: Text(tr('Otra sesión igual'))),
                        if (quick != null)
                          PopupMenuItem(value: _CardAction.saveHost, child: Text(tr('Guardar como host'))),
                        PopupMenuItem(value: _CardAction.close, child: Text(tr('Cerrar'))),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
