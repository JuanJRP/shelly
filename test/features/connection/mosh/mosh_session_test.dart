import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/connection/infrastructure/mosh/mosh_protocol.dart';
import 'package:shelly/features/connection/infrastructure/mosh/mosh_session.dart';
import 'package:shelly/features/connection/infrastructure/mosh/ocb.dart';

/// Plays the server side of the protocol: echoes keystrokes back as screen output.
class FakeMoshServer {
  FakeMoshServer._(this.socket);

  static final key = Uint8List.fromList(List.generate(16, (i) => i * 7));

  static Future<FakeMoshServer> start() async =>
      FakeMoshServer._(await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0)).._listen();

  final RawDatagramSocket socket;
  final ocb = Ocb(key);
  final assembly = FragmentAssembly();
  final typed = <int>[];
  final resizes = <String>[];
  var hostNum = 0;
  var seq = 0;
  var clientState = 0;
  var clientShutdown = false;
  Datagram? client;

  void _listen() => socket.listen((event) {
    if (event != RawSocketEvent.read) return;
    final datagram = socket.receive();
    if (datagram == null) return;
    client = datagram;
    final data = datagram.data;
    final plaintext = ocb.decrypt(Uint8List(12)..setRange(4, 12, data.sublist(0, 8)), data.sublist(8))!;
    final whole = assembly.add(plaintext.sublist(4));
    if (whole == null) return;
    final instruction = decodeInstruction(whole);
    if (instruction.newNum == moshShutdownNum) clientShutdown = true;
    if (instruction.oldNum == clientState && instruction.newNum != clientState) {
      for (final event in readProto(instruction.diff)) {
        for (final extension in readProto(event.value as Uint8List)) {
          final fields = readProto(extension.value as Uint8List);
          if (extension.number == 2) {
            final keys = fields.single.value as Uint8List;
            typed.addAll(keys);
            reply(keys);
          } else {
            resizes.add('${fields[0].value}x${fields[1].value}');
          }
        }
      }
      clientState = instruction.newNum;
    }
    send(hostNum, hostNum, Uint8List(0));
  });

  void reply(List<int> screen, {bool shutdown = false}) {
    final hostMessage = ProtoWriter()
      ..bytes(1, (ProtoWriter()..bytes(2, (ProtoWriter()..bytes(4, screen)).toBytes())).toBytes());
    final old = hostNum;
    hostNum = shutdown ? moshShutdownNum : hostNum + 1;
    send(old, hostNum, hostMessage.toBytes());
  }

  void send(int oldNum, int newNum, Uint8List diff) {
    final to = client!;
    final instruction = encodeInstruction((
      oldNum: oldNum,
      newNum: newNum,
      ackNum: clientState,
      throwawayNum: 0,
      diff: diff,
    ));
    final nonce = (ByteData(8)..setUint64(0, 0x8000000000000000 | seq++)).buffer.asUint8List();
    final plaintext = Uint8List.fromList([0, 1, 0xff, 0xff, ...encodeFragment(seq, 0, true, instruction)]);
    socket.send([...nonce, ...ocb.encrypt(Uint8List(12)..setRange(4, 12, nonce), plaintext)], to.address, to.port);
  }
}

void main() {
  late FakeMoshServer server;
  late MoshSession session;
  final screen = StringBuffer();

  setUp(() async {
    screen.clear();
    server = await FakeMoshServer.start();
    session = await MoshSession.connect(
      InternetAddress.loopbackIPv4,
      server.socket.port,
      base64.encode(FakeMoshServer.key).replaceAll('=', ''),
      columns: 80,
      rows: 24,
    );
    session.output.listen((bytes) => screen.write(utf8.decode(bytes)));
  });

  tearDown(() => server.socket.close());

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 150));

  test('sends keystrokes and resizes and shows what the server draws', () async {
    session.write(utf8.encode('ls'));
    session.write(utf8.encode('\r'));
    session.resize(100, 30);
    await settle();

    expect(utf8.decode(server.typed), 'ls\r');
    expect(server.resizes, ['80x24', '100x30']);
    expect(screen.toString(), 'ls\r');
  });

  test('ends with exit code 0 when the server shuts down', () async {
    server.reply(utf8.encode('logout'), shutdown: true);
    await session.done.timeout(const Duration(seconds: 2));

    expect(session.exitCode, 0);
    expect(screen.toString(), 'logout');
  });

  test('closing tells the server to shut down', () async {
    session.close();
    await settle();

    expect(server.clientShutdown, isTrue);
    expect(session.exitCode, isNull);
  });
}
