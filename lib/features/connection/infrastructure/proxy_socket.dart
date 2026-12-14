import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import '../../hosts/domain/value_objects/proxy.dart';
import '../../../core/i18n.dart';

class ProxyException implements Exception {
  const ProxyException(this.message);

  final String message;
}

/// A TCP connection opened through a SOCKS5 or HTTP CONNECT proxy. Bytes that arrive with the proxy's reply
/// belong to the SSH server and are passed on.
class ProxySocket implements SSHSocket {
  ProxySocket._(this._socket) {
    _subscription = _socket.listen(
      (data) {
        if (_handshaking) {
          _buffer.add(data);
          _wake();
        } else {
          _output.add(data);
        }
      },
      onDone: () {
        _closed = true;
        _wake();
        unawaited(_output.close());
      },
      onError: (Object error, StackTrace stack) {
        _closed = true;
        _wake();
        _output.addError(error, stack);
      },
    );
  }

  static Future<ProxySocket> connect(ProxyEndpoint proxy, String host, int port, {Duration? timeout}) async {
    final socket = ProxySocket._(await Socket.connect(proxy.host, proxy.port, timeout: timeout));
    try {
      await (switch (proxy.kind) {
        ProxyKind.socks5 => socket._socks5(proxy, host, port),
        ProxyKind.http => socket._httpConnect(proxy, host, port),
      }).timeout(timeout ?? const Duration(seconds: 10));
    } on Object {
      socket.destroy();
      rethrow;
    }
    socket._handshaking = false;
    final rest = socket._buffer.takeBytes();
    if (rest.isNotEmpty) socket._output.add(rest);
    return socket;
  }

  final Socket _socket;
  late final StreamSubscription<Uint8List> _subscription;
  final _output = StreamController<Uint8List>();
  final _buffer = BytesBuilder();
  var _handshaking = true;
  var _closed = false;
  Completer<void>? _waiting;

  void _wake() {
    _waiting?.complete();
    _waiting = null;
  }

  Future<Uint8List> _read(int count) async {
    while (_buffer.length < count) {
      if (_closed) throw ProxyException(tr('cerró la conexión'));
      await (_waiting = Completer<void>()).future;
    }
    final all = _buffer.takeBytes();
    _buffer.add(Uint8List.sublistView(all, count));
    return Uint8List.sublistView(all, 0, count);
  }

  Future<void> _socks5(ProxyEndpoint proxy, String host, int port) async {
    final withPassword = proxy.username != null;
    _socket.add([5, 1, if (withPassword) 2 else 0]);
    final choice = await _read(2);
    if (choice[1] == 2) {
      final user = utf8.encode(proxy.username ?? '');
      final password = utf8.encode(proxy.password ?? '');
      _socket.add([1, user.length, ...user, password.length, ...password]);
      if ((await _read(2))[1] != 0) throw ProxyException(tr('usuario o contraseña incorrectos'));
    } else if (choice[1] != 0) {
      throw ProxyException(tr('no acepta este método de autenticación'));
    }

    final name = utf8.encode(host);
    _socket.add([5, 1, 0, 3, name.length, ...name, port >> 8, port & 0xff]);
    final reply = await _read(4);
    if (reply[1] != 0) throw ProxyException(tr('rechazó la conexión (código {0})', [reply[1]]));
    final addressLength = switch (reply[3]) {
      1 => 4,
      4 => 16,
      3 => (await _read(1))[0],
      _ => throw ProxyException(tr('respuesta desconocida')),
    };
    await _read(addressLength + 2);
  }

  Future<void> _httpConnect(ProxyEndpoint proxy, String host, int port) async {
    final target = '$host:$port';
    final auth = proxy.username == null
        ? ''
        : 'Proxy-Authorization: Basic ${base64Encode(utf8.encode('${proxy.username}:${proxy.password ?? ''}'))}\r\n';
    _socket.add(ascii.encode('CONNECT $target HTTP/1.1\r\nHost: $target\r\n$auth\r\n'));

    final header = BytesBuilder();
    while (!_endsWithBlankLine(header)) {
      header.add(await _read(1));
      if (header.length > 8192) throw ProxyException(tr('respuesta demasiado larga'));
    }
    final status = latin1.decode(header.toBytes()).split('\r\n').first;
    if (!RegExp(r'^HTTP/1\.[01] 2\d\d').hasMatch(status)) throw ProxyException(status);
  }

  static bool _endsWithBlankLine(BytesBuilder bytes) {
    if (bytes.length < 4) return false;
    final tail = Uint8List.sublistView(bytes.toBytes(), bytes.length - 4);
    return tail[0] == 13 && tail[1] == 10 && tail[2] == 13 && tail[3] == 10;
  }

  @override
  Stream<Uint8List> get stream => _output.stream;

  @override
  StreamSink<List<int>> get sink => _socket;

  @override
  Future<void> get done => _socket.done;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await _socket.close();
  }

  @override
  void destroy() {
    unawaited(_subscription.cancel());
    _socket.destroy();
  }

  @override
  Future<void> flush() => _socket.flush();
}
