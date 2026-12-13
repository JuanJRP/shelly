import 'package:dartssh2/dartssh2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/keys/domain/certificate.dart';

// Throwaway keys made for this test with `ssh-keygen -s ca -I test -n deploy,root -V 20200101:20991231 user.pub`.
const _userPublic = 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMdud6wrZtKxhQ4gzl6YuUJN4AKHMoCeDaLjl0POdyPg user';
const _userPrivate = '''-----BEGIN OPENSSH PRIVATE KEY-----
b3BlbnNzaC1rZXktdjEAAAAABG5vbmUAAAAEbm9uZQAAAAAAAAABAAAAMwAAAAtzc2gtZW
QyNTUxOQAAACDHbnesK2bSsYUOIM5emLlCTeAChzKAng2i45dDzncj4AAAAIjY+kIE2PpC
BAAAAAtzc2gtZWQyNTUxOQAAACDHbnesK2bSsYUOIM5emLlCTeAChzKAng2i45dDzncj4A
AAAEDyzGR1Y2IUgoY3K8tDBZ1QrKH0cJEUbbRO9TqtR0TOwsdud6wrZtKxhQ4gzl6YuUJN
4AKHMoCeDaLjl0POdyPgAAAABHVzZXIB
-----END OPENSSH PRIVATE KEY-----
''';
const _userCertificate =
    'ssh-ed25519-cert-v01@openssh.com AAAAIHNzaC1lZDI1NTE5LWNlcnQtdjAxQG9wZW5zc2guY29tAAAAILkc80pSo9mfPR/15Ys0YzyV/Wp++ysWS1XbM1b5P1L6AAAAIMdud6wrZtKxhQ4gzl6YuUJN4AKHMoCeDaLjl0POdyPgAAAAAAAAAAAAAAABAAAABHRlc3QAAAASAAAABmRlcGxveQAAAARyb290AAAAAF4MJ1AAAAAA9IVL0AAAAAAAAACCAAAAFXBlcm1pdC1YMTEtZm9yd2FyZGluZwAAAAAAAAAXcGVybWl0LWFnZW50LWZvcndhcmRpbmcAAAAAAAAAFnBlcm1pdC1wb3J0LWZvcndhcmRpbmcAAAAAAAAACnBlcm1pdC1wdHkAAAAAAAAADnBlcm1pdC11c2VyLXJjAAAAAAAAAAAAAAAzAAAAC3NzaC1lZDI1NTE5AAAAICEqYRlffR/RLnHQxl2anupNgJ3y0/NMgg1YT3vra0u8AAAAUwAAAAtzc2gtZWQyNTUxOQAAAEBQDpEXZBRs2DUM2dcFweWzMtSUDwW455fXo5cX49Fr6lqZ0Wr1v5MgZVS6zw2O+1ZQpUQ7xjvdGfCZbCGhp0MC user';
const _otherPublic = 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJRkUn/bhn67XuYxB7rPpQKEULWJb59nHlevk8jmM2fs other';
const _hostCertificate =
    'ssh-ed25519-cert-v01@openssh.com AAAAIHNzaC1lZDI1NTE5LWNlcnQtdjAxQG9wZW5zc2guY29tAAAAIOEf3d3d9GYvG/6NkJJpGv45tQQeeAwYZVmx+Uk/qa31AAAAIJRkUn/bhn67XuYxB7rPpQKEULWJb59nHlevk8jmM2fsAAAAAAAAAAAAAAACAAAABGhvc3QAAAAAAAAAAAAAAAD//////////wAAAAAAAAAAAAAAAAAAADMAAAALc3NoLWVkMjU1MTkAAAAgISphGV99H9EucdDGXZqe6k2AnfLT80yCDVhPe+trS7wAAABTAAAAC3NzaC1lZDI1NTE5AAAAQD8volsrv2RlR6JUWVME0VsuutCqEthZkdzZvu9NYCOV9EP8Xiqqdqo5+VKnaEeXOMALKTMg5T2oHdAtd8tshw4= other';

void main() {
  test('reads the principals and expiry of a user certificate for the key', () {
    final info = readCertificate(_userPublic, _userCertificate)!;
    expect(info.principals, ['deploy', 'root']);
    expect(info.validUntil!.year, anyOf(2099, 2100));
    expect(certificateSummary(_userPublic, _userCertificate), startsWith('certificado para deploy, root hasta 2'));
  });

  test('rejects a certificate for another key, a host certificate and garbage', () {
    expect(readCertificate(_otherPublic, _userCertificate), isNull);
    expect(readCertificate(_otherPublic, _hostCertificate), isNull);
    expect(readCertificate(_userPublic, 'ssh-ed25519-cert-v01@openssh.com AAAA'), isNull);
    expect(readCertificate(_userPublic, _userPublic), isNull);
  });

  test('dartssh2 accepts what the check accepts', () {
    final pair = SSHKeyPair.fromPem(_userPrivate).single;
    final identity = SSHCertificateIdentity.fromText(pair, _userCertificate);
    expect(identity.type, 'ssh-ed25519-cert-v01@openssh.com');
  });
}
