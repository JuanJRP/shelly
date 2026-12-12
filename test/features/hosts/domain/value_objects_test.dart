import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/hosts/domain/value_objects/hostname.dart';
import 'package:shelly/features/hosts/domain/value_objects/port.dart';

void main() {
  test('port accepts 1 to 65535 only', () {
    expect(Port.create(0), isA<Err<Port>>());
    expect(Port.create(65536), isA<Err<Port>>());
    expect((Port.create(2222) as Ok<Port>).value.value, 2222);
  });

  test('hostname is trimmed and rejects blanks and spaces', () {
    expect((Hostname.create(' nas.lan ') as Ok<Hostname>).value.value, 'nas.lan');
    expect(Hostname.create('   '), isA<Err<Hostname>>());
    expect(Hostname.create('my host'), isA<Err<Hostname>>());
  });
}
