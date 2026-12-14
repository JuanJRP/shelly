import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../domain/services/security_services.dart';
import '../../../../core/i18n.dart';

const pinLength = 6;

class CreatePin {
  const CreatePin(this._pins);

  final PinStore _pins;

  Future<Result<void>> call(String pin, String confirmation) async {
    if (pin.length != pinLength || int.tryParse(pin) == null) {
      return Err(ValidationFailure(tr('El PIN debe tener {0} dígitos', [pinLength])));
    }
    if (pin != confirmation) {
      return Err(ValidationFailure(tr('Los PIN no coinciden')));
    }
    await _pins.setPin(pin);
    await _pins.setFailedAttempts(0);
    return const Ok(null);
  }
}
