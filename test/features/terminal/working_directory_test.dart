import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/domain/working_directory.dart';

void main() {
  test('reads the folder the shell reports with OSC 7', () {
    expect(directoryFromOsc7('7', ['file://nas/home/juan/app']), '/home/juan/app');
    expect(directoryFromOsc7('7', ['file:///srv/my%20site']), '/srv/my site');
    expect(directoryFromOsc7('7', ['file://nas/tmp/a', 'b']), '/tmp/a;b');
    expect(directoryFromOsc7('9', ['file://nas/tmp']), isNull);
    expect(directoryFromOsc7('7', ['http://nas/tmp']), isNull);
    expect(directoryFromOsc7('7', ['not a uri %%']), isNull);
  });
}
