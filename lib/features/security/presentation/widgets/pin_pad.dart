import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../../../shared/presentation/theme/shelly_text.dart';
import '../../application/use_cases/pin_use_cases.dart';
import '../../../../shared/presentation/widgets/shelly_backdrop.dart';
import '../../../../core/i18n.dart';

class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.onComplete, this.onBiometric, this.enabled = true});

  final Future<void> Function(String pin) onComplete;
  final VoidCallback? onBiometric;
  final bool enabled;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  var _pin = '';

  Future<void> _press(String digit) async {
    if (!widget.enabled || _pin.length == pinLength) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _pin += digit);
    if (_pin.length < pinLength) return;
    await widget.onComplete(_pin);
    if (mounted) setState(() => _pin = '');
  }

  void _delete() {
    if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    Widget key(Widget child, {VoidCallback? onTap, String? label, bool raised = true}) => Semantics(
      button: true,
      label: label,
      child: SizedBox(
        height: 64,
        child: onTap == null
            ? null
            : DecoratedBox(
                decoration: raised
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF262A31)),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [ShellyColors.surfaceRaised, Color(0xFF15181D)],
                        ),
                        boxShadow: const [BoxShadow(color: Color(0x4D000000), blurRadius: 12, offset: Offset(0, 4))],
                      )
                    : const BoxDecoration(),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: onTap,
                    child: Center(child: child),
                  ),
                ),
              ),
      ),
    );
    Widget digit(String d) => key(
      Text(d, style: ShellyText.display.copyWith(color: ShellyColors.ink, fontSize: 26)),
      onTap: () => _press(d),
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 324),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < pinLength; i++)
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length ? ShellyColors.accent : Colors.transparent,
                    border: i < _pin.length ? null : Border.all(color: const Color(0xFF4A515C), width: 2),
                    boxShadow: i < _pin.length
                        ? [BoxShadow(color: ShellyColors.accent.withValues(alpha: 0.5), blurRadius: 8)]
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 40),
          for (final row in [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  for (final d in row)
                    Expanded(
                      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: digit(d)),
                    ),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: key(
                    const Icon(Icons.fingerprint, color: ShellyColors.accent, size: 30),
                    onTap: widget.onBiometric,
                    label: tr('Usar huella'),
                    raised: false,
                  ),
                ),
              ),
              Expanded(
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: digit('0')),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: key(
                    const Icon(Icons.backspace_outlined, color: ShellyColors.inkSecondary),
                    onTap: _delete,
                    label: tr('Borrar'),
                    raised: false,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class LockLayout extends StatelessWidget {
  const LockLayout({super.key, required this.title, required this.message, this.error, required this.pad});

  final String title;
  final String message;
  final String? error;
  final Widget pad;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: ShellyBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Image.asset('assets/branding/logo.png', width: 76, height: 76),
                  const SizedBox(height: 24),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: ShellyText.display.copyWith(fontSize: 24, color: ShellyColors.ink),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    error ?? message,
                    textAlign: TextAlign.center,
                    style: ShellyText.bodySmall.copyWith(
                      color: error == null ? ShellyColors.inkMuted : ShellyColors.danger,
                    ),
                  ),
                  const SizedBox(height: 32),
                  pad,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
