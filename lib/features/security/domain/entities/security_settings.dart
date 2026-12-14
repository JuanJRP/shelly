import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../../core/i18n.dart';

part 'security_settings.freezed.dart';

enum AutoLock {
  immediately(Duration.zero, 'Al salir'),
  oneMinute(Duration(minutes: 1), 'Tras 1 min'),
  fiveMinutes(Duration(minutes: 5), 'Tras 5 min'),
  fifteenMinutes(Duration(minutes: 15), 'Tras 15 min');

  const AutoLock(this.after, this._label);

  final Duration after;
  final String _label;

  String get label => tr(_label);
}

/// Device-local: these never travel with the synced vault.
@freezed
abstract class SecuritySettings with _$SecuritySettings {
  const factory SecuritySettings({
    @Default(false) bool biometricUnlock,
    @Default(AutoLock.fiveMinutes) AutoLock autoLock,
    @Default(true) bool hideInRecents,
  }) = _SecuritySettings;
}
