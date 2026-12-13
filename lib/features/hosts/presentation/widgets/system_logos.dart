import 'dart:ui';

import '../../../../shared/presentation/theme/shelly_colors.dart';

const _brandColors = {
  'almalinux': Color(0xFF000000),
  'alpinelinux': Color(0xFF0D597F),
  'archlinux': Color(0xFF1793D1),
  'centos': Color(0xFF262577),
  'debian': Color(0xFFA81D33),
  'elementary': Color(0xFF64BAFF),
  'endeavouros': Color(0xFF7F7FFF),
  'fedora': Color(0xFF51A2DA),
  'freebsd': Color(0xFFAB2B28),
  'gentoo': Color(0xFF54487A),
  'kalilinux': Color(0xFF557C94),
  'linux': Color(0xFFFCC624),
  'linuxmint': Color(0xFF86BE43),
  'macos': Color(0xFF000000),
  'manjaro': Color(0xFF35BFA4),
  'nixos': Color(0xFF5277C3),
  'openbsd': Color(0xFFF2CA30),
  'opensuse': Color(0xFF73BA25),
  'popos': Color(0xFF48B9C7),
  'raspberrypi': Color(0xFFA22846),
  'redhat': Color(0xFFEE0000),
  'rockylinux': Color(0xFF10B981),
  'ubuntu': Color(0xFFE95420),
  'voidlinux': Color(0xFF478061),
  'zorin': Color(0xFF15A6F0),
};

/// Brand colors from Simple Icons; black logos take the text color and the darkest are lightened, or they
/// would not show on the dark background.
final systemColors = {
  for (final MapEntry(:key, :value) in _brandColors.entries)
    key: switch (value.computeLuminance()) {
      < 0.01 => ShellyColors.ink,
      < 0.1 => Color.lerp(value, ShellyColors.ink, 0.45)!,
      _ => value,
    },
};

const systemNames = {
  'almalinux': 'AlmaLinux',
  'alpinelinux': 'Alpine',
  'archlinux': 'Arch',
  'centos': 'CentOS',
  'debian': 'Debian',
  'elementary': 'elementary OS',
  'endeavouros': 'EndeavourOS',
  'fedora': 'Fedora',
  'freebsd': 'FreeBSD',
  'gentoo': 'Gentoo',
  'kalilinux': 'Kali',
  'linux': 'Linux',
  'linuxmint': 'Mint',
  'macos': 'macOS',
  'manjaro': 'Manjaro',
  'nixos': 'NixOS',
  'openbsd': 'OpenBSD',
  'opensuse': 'openSUSE',
  'popos': 'Pop!_OS',
  'raspberrypi': 'Raspberry Pi OS',
  'redhat': 'Red Hat',
  'rockylinux': 'Rocky',
  'ubuntu': 'Ubuntu',
  'voidlinux': 'Void',
  'zorin': 'Zorin',
};
