import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../application/security_providers.dart';
import '../../application/use_cases/verify_pin.dart';
import '../widgets/pin_pad.dart';
import '../../../../core/i18n.dart';

enum _Step { current, create, confirm, biometric }

/// First run when [requireCurrent] is false; changing the PIN from settings when true.
class PinSetupView extends ConsumerStatefulWidget {
  const PinSetupView({super.key, required this.onDone, this.requireCurrent = false});

  final VoidCallback onDone;
  final bool requireCurrent;

  @override
  ConsumerState<PinSetupView> createState() => _PinSetupViewState();
}

class _PinSetupViewState extends ConsumerState<PinSetupView> {
  late _Step _step = widget.requireCurrent ? _Step.current : _Step.create;
  String _first = '';
  String? _error;

  Future<void> _entered(String pin) async {
    switch (_step) {
      case _Step.current:
        final check = await ref.read(verifyPinProvider)(pin);
        setState(() {
          _error = check is PinAccepted ? null : tr('PIN incorrecto');
          if (check is PinAccepted) _step = _Step.create;
        });
      case _Step.create:
        setState(() {
          _first = pin;
          _error = null;
          _step = _Step.confirm;
        });
      case _Step.confirm:
        switch (await ref.read(createPinProvider)(_first, pin)) {
          case Ok():
            final offerBiometric = !widget.requireCurrent && await ref.read(biometricAuthProvider).isAvailable();
            if (!mounted) return;
            if (offerBiometric) {
              setState(() => _step = _Step.biometric);
            } else {
              widget.onDone();
            }
          case Err(:final failure):
            setState(() {
              _error = failure.message;
              _step = _Step.create;
            });
        }
      case _Step.biometric:
        break;
    }
  }

  Future<void> _enableBiometric() async {
    final biometrics = ref.read(biometricAuthProvider);
    if (await biometrics.authenticate(tr('Activar desbloqueo con huella'))) {
      final settings = await ref.read(securitySettingsProvider.future);
      await ref.read(securitySettingsProvider.notifier).change(settings.copyWith(biometricUnlock: true));
    }
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    if (_step == _Step.biometric) {
      return LockLayout(
        title: tr('¿Desbloquear con huella?'),
        message: tr('Podrás seguir usando el PIN. Se cambia en Ajustes.'),
        pad: Column(
          children: [
            FilledButton(onPressed: _enableBiometric, child: Text(tr('Usar huella'))),
            const SizedBox(height: 8),
            TextButton(
              onPressed: widget.onDone,
              style: TextButton.styleFrom(foregroundColor: ShellyColors.inkSecondary),
              child: Text(tr('Ahora no')),
            ),
          ],
        ),
      );
    }
    final (title, message) = switch (_step) {
      _Step.current => (tr('PIN actual'), tr('Introduce tu PIN actual')),
      _Step.create when widget.requireCurrent => (tr('Nuevo PIN'), tr('Elige un PIN de 6 dígitos')),
      _Step.create => (tr('Protege Shelly'), tr('Elige un PIN de 6 dígitos para abrir la app')),
      _ => (tr('Confirma el PIN'), tr('Escríbelo otra vez')),
    };
    return LockLayout(
      title: title,
      message: message,
      error: _error,
      pad: PinPad(key: ValueKey(_step), onComplete: _entered),
    );
  }
}
