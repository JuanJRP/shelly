import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:xterm/xterm.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../../connection/application/use_cases/connect_to_host.dart';
import '../terminal_theme.dart';
import '../view_models/terminal_view_model.dart';
import '../widgets/connection_dialogs.dart';

class TerminalScreen extends ConsumerStatefulWidget {
  const TerminalScreen({super.key, required this.hostId});

  final String hostId;

  @override
  ConsumerState<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends ConsumerState<TerminalScreen> implements ConnectionPrompts {
  TerminalViewModel get _viewModel => ref.read(terminalViewModelProvider(widget.hostId).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _viewModel.connect(this));
  }

  @override
  Future<String?> askUsername(String hostAlias) =>
      showTextPrompt(context, title: 'Usuario', subtitle: hostAlias, hint: 'root');

  @override
  Future<String?> askPassword(String target) =>
      showTextPrompt(context, title: 'Contraseña', subtitle: target, hint: 'Contraseña', obscure: true);

  @override
  Future<bool> confirmHostKey(String hostAlias, HostKeyPrompt prompt) => showHostKeyDialog(context, hostAlias, prompt);

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Desconectar?'),
        content: Text('Se cierra la sesión con el servidor.', style: ShellyText.bodySmall),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: ShellyColors.inkSecondary),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: ShellyColors.danger),
            child: const Text('Desconectar'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      _viewModel.disconnect();
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = terminalViewModelProvider(widget.hostId);
    final state = ref.watch(provider);
    ref.listen(provider, (_, next) {
      if (next.status is ConnectionCancelled) Navigator.pop(context);
    });

    return PopScope(
      canPop: state.status is! Connected,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: ShellyColors.terminalBg,
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(title: state.title, status: state.status, onBack: () => Navigator.maybePop(context)),
              Expanded(
                child: Stack(
                  children: [
                    TerminalView(
                      _viewModel.terminal,
                      theme: shellyTerminalTheme,
                      textStyle: shellyTerminalStyle,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      autofocus: true,
                      keyboardType: TextInputType.visiblePassword,
                    ),
                    if (state.status case Disconnected(:final error))
                      _DisconnectedPanel(
                        error: error,
                        onReconnect: () => _viewModel.connect(this),
                        onClose: () => Navigator.pop(context),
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.status, required this.onBack});

  final String title;
  final TerminalStatus status;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      Connected() => ('SSH · conectado', ShellyColors.success),
      Connecting() || ConnectionCancelled() => ('Conectando…', ShellyColors.accent),
      Disconnected() => ('Desconectado', ShellyColors.inkMuted),
    };
    return Container(
      height: 52,
      decoration: const BoxDecoration(
        color: ShellyColors.surfaceSunken,
        border: Border(bottom: BorderSide(color: ShellyColors.divider)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Volver',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, color: ShellyColors.inkSecondary),
          ),
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: ShellyText.body.copyWith(color: ShellyColors.ink),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(label, style: ShellyText.caption.copyWith(color: ShellyColors.inkMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DisconnectedPanel extends StatelessWidget {
  const _DisconnectedPanel({required this.error, required this.onReconnect, required this.onClose});

  final String? error;
  final VoidCallback onReconnect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ShellyColors.surfaceOverlay,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ShellyColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              error == null ? 'Sesión terminada' : 'No se pudo conectar',
              style: ShellyText.title.copyWith(color: ShellyColors.ink),
            ),
            if (error case final error?) ...[
              const SizedBox(height: 6),
              Text(error, style: ShellyText.bodySmall.copyWith(color: ShellyColors.danger)),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: onClose,
                    style: TextButton.styleFrom(foregroundColor: ShellyColors.inkSecondary),
                    child: const Text('Cerrar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(onPressed: onReconnect, child: const Text('Reconectar')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
