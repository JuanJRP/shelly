enum HostImportFormat {
  sshConfig('~/.ssh/config', 'Host nas\n  HostName nas.lan\n  User admin\n  Port 2222'),
  csv('CSV', 'alias,host,port,user\nnas,nas.lan,22,admin'),
  putty('PuTTY (.reg)', 'Exporta HKEY_CURRENT_USER\\Software\\SimonTatham\\PuTTY\\Sessions con regedit'),
  secureCrt('SecureCRT (XML)', 'Tools > Export Settings, en XML'),
  mobaXterm('MobaXterm (.mxtsessions)', 'Clic derecho en User sessions > Export all sessions');

  const HostImportFormat(this.label, this.hint);

  final String label;
  final String hint;

  List<ImportedHost> parse(String text) => switch (this) {
    sshConfig => parseSshConfig(text),
    csv => parseHostCsv(text),
    putty => parsePuttyRegistry(text),
    secureCrt => parseSecureCrtXml(text),
    mobaXterm => parseMobaXtermSessions(text),
  };
}

typedef ImportedHost = ({String alias, String address, int port, String? username});

/// The concrete hosts in an OpenSSH client config. Patterns (`*`, `?`, `!`) are skipped, as are options Shelly
/// does not import yet (IdentityFile, ProxyJump...). `Host a b` gives two hosts.
List<ImportedHost> parseSshConfig(String text) {
  final hosts = <ImportedHost>[];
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

/// One host per row: alias, address, port, user. A first row naming the columns (name/alias, host/hostname/
/// address/ip, port, user/username) sets their order; without it that order is assumed.
List<ImportedHost> parseHostCsv(String text) {
  final rows = [
    for (final line in text.split(RegExp(r'\r?\n')))
      if (line.trim().isNotEmpty) _csvFields(line),
  ];
  if (rows.isEmpty) return const [];
  const aliases = {'alias': 0, 'name': 0, 'label': 0, 'nombre': 0};
  const addresses = {'host': 1, 'hostname': 1, 'address': 1, 'ip': 1, 'direccion': 1, 'dirección': 1};
  const others = {'port': 2, 'puerto': 2, 'user': 3, 'username': 3, 'usuario': 3};
  final header = rows.first.map((f) => f.trim().toLowerCase()).toList();
  final known = {...aliases, ...addresses, ...others};
  final hasHeader = header.any(known.containsKey);
  final column = hasHeader
      ? {
          for (final (i, name) in header.indexed)
            if (known.containsKey(name)) known[name]!: i,
        }
      : {0: 0, 1: 1, 2: 2, 3: 3};
  String? field(List<String> row, int which) {
    final index = column[which];
    if (index == null || index >= row.length) return null;
    final value = row[index].trim();
    return value.isEmpty ? null : value;
  }

  return [
    for (final row in hasHeader ? rows.skip(1) : rows)
      if (field(row, 1) ?? field(row, 0) case final address?)
        (
          alias: field(row, 0) ?? address,
          address: address,
          port: int.tryParse(field(row, 2) ?? '') ?? 22,
          username: field(row, 3),
        ),
  ];
}

List<String> _csvFields(String line) {
  final separator = line.contains(';') && !line.contains(',') ? ';' : ',';
  final fields = <String>[];
  final field = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final char = line[i];
    if (char == '"') {
      if (quoted && i + 1 < line.length && line[i + 1] == '"') {
        field.write('"');
        i++;
      } else {
        quoted = !quoted;
      }
    } else if (char == separator && !quoted) {
      fields.add(field.toString());
      field.clear();
    } else {
      field.write(char);
    }
  }
  return fields..add(field.toString());
}

/// A `regedit` export of PuTTY's saved sessions. Sessions for other protocols and the default settings are
/// skipped.
List<ImportedHost> parsePuttyRegistry(String text) {
  final hosts = <ImportedHost>[];
  String? name;
  var values = <String, String>{};

  void flush() {
    final address = values['hostname'];
    final protocol = values['protocol'] ?? 'ssh';
    if (name != null && name != 'Default Settings' && address != null && address.isNotEmpty && protocol == 'ssh') {
      final at = address.lastIndexOf('@');
      hosts.add((
        alias: name,
        address: at < 0 ? address : address.substring(at + 1),
        port: int.tryParse(values['portnumber'] ?? '', radix: 16) ?? 22,
        username: (values['username']?.isNotEmpty ?? false)
            ? values['username']
            : (at < 0 ? null : address.substring(0, at)),
      ));
    }
  }

  final section = RegExp(r'^\[HKEY_CURRENT_USER\\Software\\SimonTatham\\PuTTY\\Sessions\\(.+)\]$');
  final value = RegExp(r'^"([^"]+)"=(?:"((?:[^"\\]|\\.)*)"|dword:([0-9a-fA-F]+))$');
  // regedit writes UTF-16; read as bytes it shows up with NUL characters between letters.
  for (final raw in text.replaceAll('\u0000', '').split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.startsWith('[')) {
      flush();
      final match = section.firstMatch(line);
      name = match == null ? null : Uri.decodeComponent(match[1]!);
      values = {};
    } else if (value.firstMatch(line) case final match?) {
      values[match[1]!.toLowerCase()] = match[2]?.replaceAll(r'\\', r'\') ?? match[3]!;
    }
  }
  flush();
  return hosts;
}

/// SecureCRT's XML export: each session is a `<key>` with a Hostname string inside.
List<ImportedHost> parseSecureCrtXml(String text) {
  final session = RegExp(r'<key name="([^"]*)">((?:(?!<key ).)*?)</key>', dotAll: true);
  String? value(String body, String type, String name) =>
      RegExp('<$type name="${RegExp.escape(name)}">([^<]*)</$type>').firstMatch(body)?[1]?.trim();
  String unescape(String s) => s
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
  return [
    for (final match in session.allMatches(text))
      if (value(match[2]!, 'string', 'Hostname') case final address? when address.isNotEmpty)
        if ((value(match[2]!, 'string', 'Protocol Name') ?? 'SSH2').startsWith('SSH'))
          (
            alias: unescape(match[1]!),
            address: unescape(address),
            port: int.tryParse(value(match[2]!, 'dword', '[SSH2] Port') ?? '') ?? 22,
            username: switch (value(match[2]!, 'string', 'Username')) {
              final user? when user.isNotEmpty => unescape(user),
              _ => null,
            },
          ),
  ];
}

/// MobaXterm's exported sessions: `name=#icon#type%host%port%user%...`, where type 0 is SSH.
List<ImportedHost> parseMobaXtermSessions(String text) => [
  for (final line in text.split(RegExp(r'\r?\n')))
    if (RegExp(r'^([^=]+)=\s*#\d+#0%([^%]+)%(\d*)%([^%]*)').firstMatch(line.trim()) case final match?)
      if (match[1] != 'SubRep' && match[1] != 'ImgNum')
        (
          alias: match[1]!.trim(),
          address: match[2]!.trim(),
          port: int.tryParse(match[3]!) ?? 22,
          username: match[4]!.trim().isEmpty ? null : match[4]!.trim(),
        ),
];
