import '../../../core/result.dart';
import '../../hosts/domain/value_objects/hostname.dart';

/// A server typed in the quick connect field instead of a saved host.
typedef QuickTarget = ({String? username, String address, int port});

const _prefix = 'quick:';

/// Accepts `[ssh] [user@]host[:port]` with `-p port` and `-l user` anywhere, as `ssh` does; IPv6 goes in brackets
/// when it carries a port.
QuickTarget? parseQuickConnect(String text) {
  final words = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.firstOrNull == 'ssh') words.removeAt(0);
  String? username;
  int? port;
  String? target;
  for (var i = 0; i < words.length; i++) {
    switch (words[i]) {
      case '-p':
        if (++i == words.length) return null;
        port = int.tryParse(words[i]);
        if (port == null) return null;
      case '-l':
        if (++i == words.length) return null;
        username = words[i];
      case final word:
        if (target != null) return null;
        target = word;
    }
  }
  if (target == null) return null;
  if (target.lastIndexOf('@') case final at when at >= 0) {
    username = target.substring(0, at);
    target = target.substring(at + 1);
    if (username.isEmpty) return null;
  }
  var address = target;
  if (RegExp(r'^\[(.+)\](?::(\d+))?$').firstMatch(target) case final match?) {
    address = match[1]!;
    if (match[2] case final digits?) port = int.parse(digits);
  } else if (RegExp(r'^([^:]+):(\d+)$').firstMatch(target) case final match?) {
    address = match[1]!;
    port = int.parse(match[2]!);
  }
  port ??= 22;
  if (port < 1 || port > 65535 || Hostname.create(address) is! Ok) return null;
  return (username: username, address: address, port: port);
}

String quickHostId(QuickTarget target) => '$_prefix${target.username ?? ''}\n${target.address}\n${target.port}';

QuickTarget? parseQuickHostId(String id) {
  if (!id.startsWith(_prefix)) return null;
  final [user, address, port] = id.substring(_prefix.length).split('\n');
  return (username: user.isEmpty ? null : user, address: address, port: int.parse(port));
}

/// `user@host` as typed, with the port only when it is not 22.
String quickLabel(QuickTarget target) {
  final user = target.username == null ? '' : '${target.username}@';
  final address = target.address.contains(':') && target.port != 22 ? '[${target.address}]' : target.address;
  return '$user$address${target.port == 22 ? '' : ':${target.port}'}';
}
