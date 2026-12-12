typedef SshConfigHost = ({String alias, String address, int port, String? username});

/// The concrete hosts in an OpenSSH client config. Patterns (`*`, `?`, `!`) are skipped, as are options Shelly
/// does not import yet (IdentityFile, ProxyJump...). `Host a b` gives two hosts.
List<SshConfigHost> parseSshConfig(String text) {
  final hosts = <SshConfigHost>[];
  List<String> aliases = const [];
  Map<String, String> options = {};

  void flush() {
    for (final alias in aliases) {
      final port = int.tryParse(options['port'] ?? '') ?? 22;
      hosts.add((alias: alias, address: options['hostname'] ?? alias, port: port, username: options['user']));
    }
  }

  for (final raw in text.split('\n')) {
    final line = raw.split('#').first.trim();
    if (line.isEmpty) continue;
    final match = RegExp(r'^([^\s=]+)\s*=?\s*(.*)$').firstMatch(line);
    if (match == null) continue;
    final key = match[1]!.toLowerCase();
    final value = match[2]!.trim().replaceAll('"', '');
    if (key == 'host' || key == 'match') {
      flush();
      aliases = key == 'match'
          ? const []
          : [
              for (final alias in value.split(RegExp(r'\s+')))
                if (!alias.contains(RegExp(r'[*?!]'))) alias,
            ];
      options = {};
    } else {
      // First value wins, as in ssh itself.
      options.putIfAbsent(key, () => value);
    }
  }
  flush();
  return hosts;
}
