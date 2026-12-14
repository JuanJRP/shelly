import 'package:freezed_annotation/freezed_annotation.dart';

import '../value_objects/hostname.dart';
import '../value_objects/proxy.dart';
import '../host_system.dart';
import 'group.dart';
import '../value_objects/port.dart';
import '../../../../core/i18n.dart';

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

    /// `socks5://` or `http://` URL the first connection goes through; see [parseProxy].
    String? proxy,
    @Default(false) bool agentForwarding,

    /// The SSH login only starts `mosh-server`; the session then runs over Mosh's UDP protocol.
    @Default(false) bool mosh,

    /// Name of a terminal theme or font; null follows the app's terminal settings.
    String? terminalTheme,
    String? terminalFont,

    /// `latin1` for servers that still use ISO-8859-1; null is UTF-8.
    String? encoding,

    /// Sent before the shell starts; servers only accept the names in their `AcceptEnv`.
    @Default(<String, String>{}) Map<String, String> environment,
    String? startupCommand,
    @Default(<String>[]) List<String> tags,

    /// Seen at the last connection; see [systemFromInfo].
    String? system,
  }) = _Host;
}

/// `user@address:port` as typed in a terminal, leaving out what is default.
String hostTarget(Host host) {
  final user = host.username == null ? '' : '${host.username}@';
  final port = host.port.value == 22 ? '' : ':${host.port.value}';
  return '$user${host.address.value}$port';
}

/// The line under the alias in the host list, like `SSH · juanjrp · Ubuntu`.
String hostSummary(Host host, {String? username, String? systemName, String? via}) => [
  switch (host.protocol) {
    Protocol.telnet => 'Telnet',
    _ when host.mosh => 'Mosh',
    _ => 'SSH',
  },
  ?username,
  ?systemName,
  if (via != null) tr('vía {0}', [via]),
].join(' · ');

/// The host as it connects: what it leaves empty comes from its group.
Host withGroupDefaults(Host host, Group? group) => group == null
    ? host
    : host.copyWith(
        username: host.username ?? group.username,
        identityId: host.identityId ?? group.identityId,
        startupCommand: host.startupCommand ?? group.startupCommand,
      );
