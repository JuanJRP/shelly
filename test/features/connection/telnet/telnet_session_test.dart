import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/connection/domain/services/ssh_connector.dart';
import 'package:shelly/features/connection/infrastructure/telnet/telnet_session.dart';

const iac = 255, dont = 254, doo = 253, wont = 252, will = 251, sb = 250, se = 240;

void main() {
  test('negotiates echo, window size and terminal type, and keeps text apart from commands', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final received = <int>[];
    final gotEnough = Completer<void>();
    late Socket peer;
    server.listen((socket) {
      peer = socket;
      socket.listen((data) {
        received.addAll(data);
        if (received.length >= 51 && !gotEnough.isCompleted) gotEnough.complete();
      });
      // Split in the middle of a command on purpose.
      socket.add([iac, will, 1, iac, doo, 31, iac]);
      Timer(const Duration(milliseconds: 50), () {
        socket.add([doo, 39, iac, sb, 24, 1, iac, se, ...'login: '.codeUnits, iac, iac]);
      });
    });

    final session =
        (await TelnetSession.connect('127.0.0.1', server.port, columns: 80, rows: 300) as Ok<ShellSession>).value;
    final output = <int>[];
    final sub = session.output.listen(output.addAll);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    session.write('ab\r'.codeUnits);
    session.resize(100, 30);
    await gotEnough.future.timeout(const Duration(seconds: 2));

    expect(output, [...'login: '.codeUnits, 255]);
    expect(received, [
      iac, doo, 1, // agree to the server echoing
      iac, will, 31, iac, sb, 31, 0, 80, 1, 44, iac, se, // NAWS 80x300
      iac, wont, 39, // NEW-ENVIRON refused
      iac, sb, 24, 0, ...'XTERM-256COLOR'.codeUnits, iac, se,
      ...'ab\r'.codeUnits, 0, // bare CR gets a NUL
      iac, sb, 31, 0, 100, 0, 30, iac, se,
    ]);

    session.close();
    await sub.cancel();
    peer.destroy();
    await server.close();
  });

  test('the session ends when the server closes', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((socket) => socket.close());
    final session =
        (await TelnetSession.connect('127.0.0.1', server.port, columns: 80, rows: 24) as Ok<ShellSession>).value;
    session.output.listen((_) {});
    await session.done.timeout(const Duration(seconds: 2));
    expect(session.exitCode, 0);
    await server.close();
  });
}
