import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';

part 'hostname.freezed.dart';

@freezed
abstract class Hostname with _$Hostname {
  const factory Hostname._(String value) = _Hostname;

  static Result<Hostname> create(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return const Err(ValidationFailure('Hostname is empty'));
    }
    if (trimmed.length > 253 || trimmed.contains(RegExp(r'\s'))) {
      return Err(ValidationFailure('Invalid hostname: $value'));
    }
    return Ok(Hostname._(trimmed));
  }
}
