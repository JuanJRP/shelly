import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/hosts/domain/lan_discovery.dart';

void main() {
  test('sweeps the /24 of private addresses only', () {
    final around = neighbours('192.168.1.6');
    expect(around, hasLength(253));
    expect(around, isNot(contains('192.168.1.6')));
    expect(around.first, '192.168.1.1');
    expect(around.last, '192.168.1.254');
    expect(neighbours('172.20.0.9'), hasLength(253));
    expect(neighbours('8.8.8.8'), isEmpty);
    expect(neighbours('172.32.0.1'), isEmpty);
    expect(neighbours('fe80::1'), isEmpty);
  });

  test('names a machine by its reverse DNS name without the local domain', () {
    expect(lanAlias('10.0.0.4', 'nas.local'), 'nas');
    expect(lanAlias('10.0.0.4', 'pi.home.arpa'), 'pi');
    expect(lanAlias('10.0.0.4', 'build.corp.example.com'), 'build.corp.example.com');
    expect(lanAlias('10.0.0.4', '10.0.0.4'), '10.0.0.4');
    expect(lanAlias('10.0.0.4', null), '10.0.0.4');
  });

}
