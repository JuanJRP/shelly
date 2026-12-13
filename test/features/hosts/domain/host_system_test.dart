import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/hosts/domain/host_system.dart';

void main() {
  test('reads the system from os-release and uname', () {
    expect(systemFromInfo('NAME="Ubuntu"\nID=ubuntu\nID_LIKE=debian\n'), 'ubuntu');
    expect(systemFromInfo('ID="rocky"\nID_LIKE="rhel centos fedora"'), 'rockylinux');
    expect(systemFromInfo('ID=pop\nID_LIKE="ubuntu debian"'), 'popos');
    expect(systemFromInfo('ID=raspbian\nID_LIKE=debian'), 'raspberrypi');
    expect(systemFromInfo('ID=opensuse-tumbleweed\nID_LIKE="opensuse suse"'), 'opensuse');
    expect(systemFromInfo('ID=someos\nID_LIKE="debian"'), 'debian');
    expect(systemFromInfo('ID=someos'), 'linux');
    expect(systemFromInfo('Darwin\n'), 'macos');
    expect(systemFromInfo('FreeBSD'), 'freebsd');
    expect(systemFromInfo('OpenBSD'), 'openbsd');
    expect(systemFromInfo('Linux'), 'linux');
  });

  test('ignores output that is not a system', () {
    expect(systemFromInfo(''), isNull);
    expect(systemFromInfo("'cat' is not recognized as an internal or external command"), isNull);
  });

  test('every detected system has a logo name', () {
    expect(knownSystems, containsAll(['ubuntu', 'debian', 'linux', 'macos', 'freebsd']));
  });
}
