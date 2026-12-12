import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../hosts/domain/value_objects/hostname.dart';
import '../../../hosts/domain/value_objects/port.dart';

part 'port_forward_rule.freezed.dart';

enum ForwardType { local, remote, dynamic }

@freezed
abstract class PortForwardRule with _$PortForwardRule {
  const factory PortForwardRule({
    required String id,
    required String hostId,
    required ForwardType type,
    required Port bindPort,
    @Default('127.0.0.1') String bindAddress,
    Hostname? destinationHost,
    Port? destinationPort,
  }) = _PortForwardRule;
}
