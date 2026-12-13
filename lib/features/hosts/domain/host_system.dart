/// Systems with a logo, named as Simple Icons names them.
const knownSystems = {
  'almalinux',
  'alpinelinux',
  'archlinux',
  'centos',
  'debian',
  'elementary',
  'endeavouros',
  'fedora',
  'freebsd',
  'gentoo',
  'kalilinux',
  'linux',
  'linuxmint',
  'macos',
  'manjaro',
  'nixos',
  'openbsd',
  'opensuse',
  'popos',
  'raspberrypi',
  'redhat',
  'rockylinux',
  'ubuntu',
  'voidlinux',
  'zorin',
};

const _osReleaseIds = {
  'alpine': 'alpinelinux',
  'arch': 'archlinux',
  'kali': 'kalilinux',
  'opensuse-leap': 'opensuse',
  'opensuse-tumbleweed': 'opensuse',
  'sles': 'opensuse',
  'suse': 'opensuse',
  'pop': 'popos',
  'raspbian': 'raspberrypi',
  'rhel': 'redhat',
  'rocky': 'rockylinux',
  'void': 'voidlinux',
};

const _unameNames = {'Darwin': 'macos', 'FreeBSD': 'freebsd', 'OpenBSD': 'openbsd', 'Linux': 'linux'};

/// The system in the output of `cat /etc/os-release || uname -s`; null when it is neither.
String? systemFromInfo(String output) {
  final fields = {
    for (final line in output.split('\n'))
      if (line.indexOf('=') case final i when i > 0) line.substring(0, i).trim(): _unquote(line.substring(i + 1)),
  };
  if (fields['ID'] case final id?) {
    for (final candidate in [id, ...?fields['ID_LIKE']?.split(' ')]) {
      final system = _osReleaseIds[candidate] ?? candidate;
      if (knownSystems.contains(system)) return system;
    }
    return 'linux';
  }
  return _unameNames[output.trim()];
}

String _unquote(String value) => value.trim().replaceAll(RegExp(r'''^["']|["']$'''), '');
