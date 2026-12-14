import 'package:flutter/material.dart';

import '../theme/shelly_colors.dart';
import '../theme/shelly_text.dart';
import '../../../features/connection/application/use_cases/connect_to_host.dart';
import '../../../core/i18n.dart';

Future<String?> showTextPrompt(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String hint,
  bool obscure = false,
}) => showDialog<String>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _TextPromptDialog(title: title, subtitle: subtitle, hint: hint, obscure: obscure),
);

class _TextPromptDialog extends StatefulWidget {
  const _TextPromptDialog({required this.title, required this.subtitle, required this.hint, required this.obscure});

  final String title;
  final String subtitle;
  final String hint;
  final bool obscure;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  final _value = TextEditingController();

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.subtitle, style: ShellyText.data.copyWith(color: ShellyColors.inkMuted)),
          const SizedBox(height: 12),
          TextField(
            controller: _value,
            autofocus: true,
            obscureText: widget.obscure,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(hintText: widget.hint),
            onSubmitted: (value) => Navigator.pop(context, value),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: ShellyColors.inkSecondary),
          child: Text(tr('Cancelar')),
        ),
        TextButton(onPressed: () => Navigator.pop(context, _value.text), child: Text(tr('Conectar'))),
      ],
    );
  }
}

Future<bool> showHostKeyDialog(BuildContext context, String hostAlias, HostKeyPrompt prompt) async {
  final changed = prompt.previousFingerprint != null;
  final tone = changed ? ShellyColors.danger : ShellyColors.accent;
  final trusted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(changed ? tr('La huella cambió') : tr('Huella desconocida')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: tone.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(6)),
            child: Text(
              changed ? tr('Posible suplantación') : tr('Host nuevo'),
              style: ShellyText.caption.copyWith(color: tone, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            changed
                ? tr(
                    'La huella de {0} no coincide con la guardada. Puede ser una reinstalación del servidor o alguien '
                    'interceptando la conexión. Confía solo si sabes por qué cambió.',
                    [hostAlias],
                  )
                : tr(
                    'Es la primera vez que te conectas a {0}. Comprueba que la huella coincide con la del servidor '
                    'antes de confiar.',
                    [hostAlias],
                  ),
            style: ShellyText.bodySmall.copyWith(color: ShellyColors.inkSecondary),
          ),
          const SizedBox(height: 12),
          _Fingerprint(label: tr('{0} · nueva', [prompt.presented.keyType]), value: prompt.presented.fingerprint),
          if (prompt.previousFingerprint case final previous?) ...[
            const SizedBox(height: 8),
            _Fingerprint(label: tr('guardada'), value: previous),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(foregroundColor: ShellyColors.inkSecondary),
          child: Text(tr('Cancelar')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: tone),
          child: Text(changed ? tr('Confiar en la nueva') : tr('Confiar')),
        ),
      ],
    ),
  );
  return trusted ?? false;
}

class _Fingerprint extends StatelessWidget {
  const _Fingerprint({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ShellyColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ShellyColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: ShellyText.overline.copyWith(color: ShellyColors.inkMuted)),
          const SizedBox(height: 4),
          SelectableText(value, style: ShellyText.data.copyWith(color: ShellyColors.ink)),
        ],
      ),
    );
  }
}
