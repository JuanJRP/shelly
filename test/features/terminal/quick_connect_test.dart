import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/domain/quick_connect.dart';

void main() {
  test('reads what people type to connect', () {
    expect(parseQuickConnect('juan@192.168.1.20'), (username: 'juan', address: '192.168.1.20', port: 22));
    expect(parseQuickConnect('ssh juan@nas.lan -p 2222'), (username: 'juan', address: 'nas.lan', port: 2222));
    expect(parseQuickConnect('  pi@raspberrypi.local:2200 '), (
      username: 'pi',
      address: 'raspberrypi.local',
      port: 2200,
    ));
    expect(parseQuickConnect('-p 23 router.lan -l admin'), (username: 'admin', address: 'router.lan', port: 23));
    expect(parseQuickConnect('server.example.com'), (username: null, address: 'server.example.com', port: 22));
    expect(parseQuickConnect('root@[fe80::1]:2022'), (username: 'root', address: 'fe80::1', port: 2022));
  });

  test('refuses what cannot be a target', () {
    expect(parseQuickConnect(''), isNull);
    expect(parseQuickConnect('ssh'), isNull);
    expect(parseQuickConnect('juan@'), isNull);
    expect(parseQuickConnect('nas.lan -p 70000'), isNull);
    expect(parseQuickConnect('nas.lan -p'), isNull);
    expect(parseQuickConnect('a b'), isNull);
  });

  test('a quick target survives as a session host id', () {
    const target = (username: 'juan', address: 'nas.lan', port: 2222);
    expect(parseQuickHostId(quickHostId(target)), target);
    expect(parseQuickHostId(quickHostId((username: null, address: 'fe80::1', port: 22))), (
      username: null,
      address: 'fe80::1',
      port: 22,
    ));
    expect(parseQuickHostId('3f2a-host-id'), isNull);
    expect(quickLabel(target), 'juan@nas.lan:2222');
    expect(quickLabel((username: null, address: 'nas.lan', port: 22)), 'nas.lan');
  });
}
