import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/domain/alerts.dart';

void main() {
  test('reads OSC 9 and OSC 777 notifications and skips progress reports', () {
    expect(notificationRequest('9', ['build done; 0 errors']), (title: null, body: 'build done; 0 errors'));
    expect(notificationRequest('9', ['4', '1', '50']), isNull);
    expect(notificationRequest('777', ['notify', 'make', 'terminado']), (title: 'make', body: 'terminado'));
    expect(notificationRequest('777', ['preexec']), isNull);
    expect(notificationRequest('52', ['c', 'aGVsbG8=']), isNull);
  });
}
