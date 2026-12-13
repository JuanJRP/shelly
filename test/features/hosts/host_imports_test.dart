import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/hosts/domain/host_imports.dart';

void main() {
  test('CSV with a header in any order, quotes and an address-only row', () {
    const csv =
        'User,Name,Host,Port\n'
        'admin,"Servidor, casa",nas.lan,2222\n'
        ',,10.0.0.5,\n';
    expect(parseHostCsv(csv), [
      (alias: 'Servidor, casa', address: 'nas.lan', port: 2222, username: 'admin'),
      (alias: '10.0.0.5', address: '10.0.0.5', port: 22, username: null),
    ]);
  });

  test('CSV without a header and with semicolons', () {
    expect(parseHostCsv('web;web.example.com;22;deploy'), [
      (alias: 'web', address: 'web.example.com', port: 22, username: 'deploy'),
    ]);
  });

  test('PuTTY registry export, skipping defaults and telnet sessions', () {
    const reg = r'''Windows Registry Editor Version 5.00

[HKEY_CURRENT_USER\Software\SimonTatham\PuTTY\Sessions\Default%20Settings]
"HostName"=""

[HKEY_CURRENT_USER\Software\SimonTatham\PuTTY\Sessions\My%20NAS]
"HostName"="root@nas.lan"
"PortNumber"=dword:000008ae
"Protocol"="ssh"
"UserName"=""

[HKEY_CURRENT_USER\Software\SimonTatham\PuTTY\Sessions\router]
"HostName"="192.168.1.1"
"PortNumber"=dword:00000017
"Protocol"="telnet"
''';
    expect(parsePuttyRegistry(reg), [(alias: 'My NAS', address: 'nas.lan', port: 2222, username: 'root')]);
  });

  test('SecureCRT XML export, sessions inside folders', () {
    const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<VanDyke version="3.0">
  <key name="Sessions">
    <key name="Work">
      <key name="db &amp; cache">
        <string name="Hostname">db.internal</string>
        <string name="Protocol Name">SSH2</string>
        <dword name="[SSH2] Port">2200</dword>
        <string name="Username">ops</string>
      </key>
    </key>
    <key name="Default">
      <string name="Hostname"></string>
    </key>
  </key>
</VanDyke>''';
    expect(parseSecureCrtXml(xml), [(alias: 'db & cache', address: 'db.internal', port: 2200, username: 'ops')]);
  });

  test('MobaXterm sessions: SSH only', () {
    const moba =
        '[Bookmarks]\n'
        'SubRep=\n'
        'ImgNum=42\n'
        'pi=#109#0%raspberrypi.local%22%pi%%-1%-1%%%22%%0%0%0%%%-1%0%0%0%%1080%%0%0%1#MobaFont%10%0%0%-1\n'
        'old switch=#98#1%10.0.0.2%23%%%2%%%%%0%0%%1080%#MobaFont%10%0%0%-1\n';
    expect(parseMobaXtermSessions(moba), [(alias: 'pi', address: 'raspberrypi.local', port: 22, username: 'pi')]);
  });
}
