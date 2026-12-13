import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/domain/serial.dart';
import 'package:shelly/features/terminal/infrastructure/serial/stream_shell_session.dart';

void main() {
  test('serial host ids carry the device and the speed', () {
    expect(parseSerialHostId(serialHostId('/dev/ttyUSB0', 115200)), (deviceId: '/dev/ttyUSB0', baud: 115200));
    expect(parseSerialHostId(serialHostId('1002', 9600)), (deviceId: '1002', baud: 9600));
    expect(parseSerialHostId('local'), isNull);
    expect(parseSerialHostId('3f2a-host-id'), isNull);
  });

  test('a serial session passes bytes both ways and ends when the line closes', () async {
    final line = StreamController<List<int>>();
    final written = <List<int>>[];
    var closed = false;
    final session = StreamShellSession(line.stream, written.add, () async => closed = true);

    final received = <List<int>>[];
    session.output.listen(received.add);
    line.add([104, 105]);
    session.write([13]);
    await line.close();
    await session.done;

    expect(received, [
      [104, 105],
    ]);
    expect(written, [
      [13],
    ]);
    expect(closed, isTrue);
    expect(session.exitCode, isNull);
    session.write([1]);
    expect(written, hasLength(1));
  });
}
