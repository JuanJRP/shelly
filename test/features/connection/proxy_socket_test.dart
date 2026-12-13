import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/connection/infrastructure/proxy_socket.dart';
import 'package:shelly/features/hosts/domain/value_objects/proxy.dart';

/// A proxy that checks the handshake, then answers with [banner] as if it were the SSH server.
Future<ServerSocket> fakeProxy(ProxyKind kind, {String banner = 'SSH-2.0-test\r\n'}) async {
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((client) {
    final received = <int>[];
    var stage = 0;
    client.listen((data) {
      received.addAll(data);
      if (kind == ProxyKind.http && utf8.decode(received, allowMalformed: true).contains('\r\n\r\n')) {
        expect(utf8.decode(received), startsWith('CONNECT target.lan:22 HTTP/1.1'));
        expect(utf8.decode(received), contains('Proxy-Authorization: Basic ${base64Encode(utf8.encode('me:pw'))}'));
        client.add(utf8.encode('HTTP/1.1 200 Connection established\r\n\r\n$banner'));
        received.clear();
      }
      if (kind == ProxyKind.socks5) {
        if (stage == 0 && received.length >= 3) {
          expect(received, [5, 1, 2]);
          client.add([5, 2]);
          received.clear();
          stage = 1;
        } else if (stage == 1 && received.length >= 7) {
          expect(received, [1, 2, ...utf8.encode('me'), 2, ...utf8.encode('pw')]);
          client.add([1, 0]);
          received.clear();
          stage = 2;
        } else if (stage == 2 && received.length >= 7 + 'target.lan'.length) {
          expect(received, [5, 1, 0, 3, 10, ...utf8.encode('target.lan'), 0, 22]);
          client.add([5, 0, 0, 1, 127, 0, 0, 1, 0, 22, ...utf8.encode(banner)]);
          received.clear();
          stage = 3;
        }
      }
    });
  });
  return server;
}

void main() {
  for (final kind in ProxyKind.values) {
    test('connects through a ${kind.name} proxy and passes on what follows the reply', () async {
      final server = await fakeProxy(kind);
      addTearDown(server.close);
      final proxy = (kind: kind, host: '127.0.0.1', port: server.port, username: 'me', password: 'pw');

      final socket = await ProxySocket.connect(proxy, 'target.lan', 22);
      final first = await socket.stream.first;
      expect(utf8.decode(first), 'SSH-2.0-test\r\n');
      socket.destroy();
    });
  }

  test('parses proxy URLs', () {
    expect(parseProxy('socks5://u:p%40ss@10.0.0.1:9050'), (
      kind: ProxyKind.socks5,
      host: '10.0.0.1',
      port: 9050,
      username: 'u',
      password: 'p@ss',
    ));
    expect(parseProxy('http://proxy.lan')?.port, 8080);
    expect(parseProxy('ftp://x'), isNull);
  });
}
