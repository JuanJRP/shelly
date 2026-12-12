import '../../domain/services/security_services.dart';

sealed class PinCheck {
  const PinCheck();
}

final class PinAccepted extends PinCheck {
  const PinAccepted();
}

final class PinRejected extends PinCheck {
  const PinRejected({this.retryAfter});

  /// Set once too many wrong PINs were entered; no attempt is checked until it passes.
  final Duration? retryAfter;
}

class VerifyPin {
  VerifyPin(this._pins, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const freeAttempts = 5;
  static const _maxWait = Duration(hours: 1);

  final PinStore _pins;
  final DateTime Function() _clock;
  DateTime? _blockedUntil;

  /// After [freeAttempts] failures each further one doubles the wait from 30 s, up to an hour. The failure count
  /// is persisted so that restarting the app does not reset it; the wait itself restarts with the app.
  Future<PinCheck> call(String pin) async {
    final now = _clock();
    if (_blockedUntil case final until? when now.isBefore(until)) {
      return PinRejected(retryAfter: until.difference(now));
    }
    if (await _pins.verify(pin)) {
      await _pins.setFailedAttempts(0);
      _blockedUntil = null;
      return const PinAccepted();
    }
    final failures = await _pins.failedAttempts() + 1;
    await _pins.setFailedAttempts(failures);
    if (failures < freeAttempts) return const PinRejected();

    final doubled = const Duration(seconds: 30) * (1 << (failures - freeAttempts).clamp(0, 7));
    final wait = doubled > _maxWait ? _maxWait : doubled;
    _blockedUntil = now.add(wait);
    return PinRejected(retryAfter: wait);
  }
}
