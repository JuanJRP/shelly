import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';

part 'port.freezed.dart';

@freezed
abstract class Port with _$Port {
  const factory Port._(int value) = _Port;

  static const ssh = Port._(22);

  static Result<Port> create(int value) {
    if (value < 1 || value > 65535) {
      return Err(ValidationFailure('Port out of range: $value'));
    }
    return Ok(Port._(value));
  }
}
