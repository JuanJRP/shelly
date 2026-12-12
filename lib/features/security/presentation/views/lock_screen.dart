import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/security_providers.dart';
import '../../application/use_cases/verify_pin.dart';
import '../widgets/pin_pad.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String? _error;
  bool _biometric = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric(automatic: true));
  }

  Future<void> _tryBiometric({bool automatic = false}) async {
    final settings = await ref.read(securitySettingsProvider.future);
    final biometrics = ref.read(biometricAuthProvider);
    final available = settings.biometricUnlock && await biometrics.isAvailable();
    if (!mounted) return;
    setState(() => _biometric = available);
    if (!available) return;
    if (await biometrics.authenticate('Desbloquear Shelly')) {
      ref.read(appLockProvider.notifier).unlock();
    } else if (!automatic && mounted) {
      setState(() => _error = 'No se reconoció la huella');
    }
  }

  Future<void> _submit(String pin) async {
    switch (await ref.read(verifyPinProvider)(pin)) {
      case PinAccepted():
        ref.read(appLockProvider.notifier).unlock();
      case PinRejected(:final retryAfter?):
        if (mounted) setState(() => _error = 'Demasiados intentos. Espera ${_describe(retryAfter)}');
      case PinRejected():
        if (mounted) setState(() => _error = 'PIN incorrecto');
    }
  }

  @override
  Widget build(BuildContext context) {
    return LockLayout(
      title: 'Shelly está bloqueado',
      message: _biometric ? 'Introduce tu PIN o usa la huella' : 'Introduce tu PIN',
      error: _error,
      pad: PinPad(onComplete: _submit, onBiometric: _biometric ? _tryBiometric : null),
    );
  }
}

String _describe(Duration wait) => wait.inMinutes >= 1 ? '${wait.inMinutes + 1} min' : '${wait.inSeconds + 1} s';
