import 'package:freezed_annotation/freezed_annotation.dart';

import '../value_objects/hostname.dart';
import '../value_objects/port.dart';

part 'host.freezed.dart';

enum Protocol { ssh, mosh, telnet }

@freezed
abstract class Host with _$Host {
  const factory Host({
    required String id,
    required String alias,
    required Hostname address,
    @Default(Port.ssh) Port port,
    @Default(Protocol.ssh) Protocol protocol,
    String? username,
    String? identityId,
    String? groupId,
    String? jumpHostId,
    String? startupCommand,
    @Default(<String>[]) List<String> tags,
  }) = _Host;
}

/// `user@address:port` as typed in a terminal, leaving out what is default.
String hostTarget(Host host) {
  final user = host.username == null ? '' : '${host.username}@';
  final port = host.port.value == 22 ? '' : ':${host.port.value}';
  return '$user${host.address.value}$port';
}
