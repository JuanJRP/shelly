import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../domain/entities/port_forward_rule.dart';
import '../../domain/services/ssh_connector.dart';
import 'mosh_protocol.dart';
import 'ocb.dart';
import '../../../../core/i18n.dart';

class MoshException implements Exception {
  const MoshException(this.message);

  final String message;
}

/// A Mosh client session over UDP. The server keeps the screen; it sends the changes since the screen this
/// client last acknowledged, and this client sends every keystroke the server has not acknowledged yet.
/// Only the current screen is kept, so a change based on an older one is dropped and the server, seeing no
/// acknowledgment, sends it again from the screen acknowledged here.
class MoshSession implements ShellSession {
  MoshSession._(this._socket, this._server, this._port, Uint8List key) : _ocb = Ocb(key);

  /// [key] is the 22-character key printed by `mosh-server`.
  static Future<MoshSession> connect(
    InternetAddress server,
    int port,
    String key, {
    required int columns,
    required int rows,
  }) async {
    final Uint8List keyBytes;
    try {
      keyBytes = base64.decode('$key==');
    } on FormatException {
      throw MoshException(tr('mosh-server devolvió una clave inválida'));
    }
    if (keyBytes.length != 16) throw MoshException(tr('mosh-server devolvió una clave inválida'));
    final socket = await RawDatagramSocket.bind(
      server.type == InternetAddressType.IPv6 ? InternetAddress.anyIPv6 : InternetAddress.anyIPv4,
      0,
    );
    final session = MoshSession._(socket, server, port, keyBytes).._start(columns, rows);
    try {
      await session._firstReply.future.timeout(_firstReplyTimeout);
    } on TimeoutException {
      session._finish(null);
      throw MoshException(tr('mosh-server no respondió por UDP en el puerto {0} (¿firewall?)', [port]));
    }
    return session;
  }

  static const _firstReplyTimeout = Duration(seconds: 10);
  static const _tick = Duration(milliseconds: 20);
  static const _ackDelay = 20;
  static const _resendAfter = 300;
  static const _keepAliveAfter = 3000;
  static const _fragmentSize = 1000;

  final RawDatagramSocket _socket;
  final InternetAddress _server;
  final int _port;
  final Ocb _ocb;
  final _clock = Stopwatch()..start();
  final _output = StreamController<List<int>>();
  final _done = Completer<void>();
  final _firstReply = Completer<void>();
  final _assembly = FragmentAssembly();
  Timer? _timer;

  var _sendSeq = 0;
  var _expectedSeq = 0;
  var _fragmentId = 0;
  var _lastSend = -_keepAliveAfter;
  var _savedTimestamp = -1;
  var _savedAt = 0;

  var _userNum = 0;
  var _userAcked = 0;
  final _pending = <(int, UserEvent)>[];
  var _closing = false;

  var _hostNum = 0;
  int? _ackRequestedAt;
  int? _exitCode;

  void _start(int columns, int rows) {
    _socket.listen((event) {
      if (event == RawSocketEvent.read) _receive();
    });
    _timer = Timer.periodic(_tick, (_) => _onTick());
    _push(Resize(columns, rows));
  }

  @override
  Stream<List<int>> get output => _output.stream;

  @override
  Future<void> get done => _done.future;

  @override
  int? get exitCode => _exitCode;

  @override
  void write(List<int> data) => _push(Keystrokes(data));

  @override
  void resize(int columns, int rows) => _push(Resize(columns, rows));

  @override
  Future<Result<void>> startForward(PortForwardRule rule) async =>
      Err(ConnectionFailure(tr('Con Mosh no hay port forwarding')));

  @override
  Future<Duration?> ping() async => null;

  @override
  void close() {
    if (_done.isCompleted) return;
    _closing = true;
    for (var i = 0; i < 3; i++) {
      _send();
    }
    _finish(null);
  }

  void _push(UserEvent event) {
    if (_done.isCompleted) return;
    _pending.add((++_userNum, event));
    _send();
  }

  void _onTick() {
    final now = _clock.elapsedMilliseconds;
    final ackRequestedAt = _ackRequestedAt;
    if ((ackRequestedAt != null && now - ackRequestedAt >= _ackDelay) ||
        (_userNum != _userAcked && now - _lastSend >= _resendAfter) ||
        now - _lastSend >= _keepAliveAfter) {
      _send();
    }
  }

  void _send() {
    final diff = _userNum == _userAcked
        ? Uint8List(0)
        : encodeUserMessage([
            for (final (num, event) in _pending)
              if (num > _userAcked) event,
          ]);
    final instruction = encodeInstruction((
      oldNum: _userAcked,
      newNum: _closing ? moshShutdownNum : _userNum,
      ackNum: _hostNum,
      throwawayNum: _userAcked,
      diff: diff,
    ));
    final id = _fragmentId++;
    for (var number = 0; ; number++) {
      final start = number * _fragmentSize;
      final end = min(start + _fragmentSize, instruction.length);
      final last = end == instruction.length;
      _sendPacket(encodeFragment(id, number, last, Uint8List.sublistView(instruction, start, end)));
      if (last) break;
    }
    _lastSend = _clock.elapsedMilliseconds;
    _ackRequestedAt = null;
  }

  void _sendPacket(Uint8List payload) {
    final now = _clock.elapsedMilliseconds;
    var reply = noTimestamp;
    if (_savedTimestamp >= 0 && now - _savedAt < 1000) {
      reply = (_savedTimestamp + now - _savedAt) & 0xffff;
      _savedTimestamp = -1;
    }
    var timestamp = now & 0xffff;
    if (timestamp == noTimestamp) timestamp = 0;
    final plaintext =
        (BytesBuilder(copy: false)
              ..add([timestamp >> 8, timestamp & 0xff, reply >> 8, reply & 0xff])
              ..add(payload))
            .takeBytes();
    final nonce = (ByteData(8)..setUint64(0, _sendSeq++)).buffer.asUint8List();
    final datagram =
        (BytesBuilder(copy: false)
              ..add(nonce)
              ..add(_ocb.encrypt(_fullNonce(nonce), plaintext)))
            .takeBytes();
    try {
      _socket.send(datagram, _server, _port);
    } on SocketException {
      // No network right now; the next tick tries again, which is how Mosh survives switching networks.
    }
  }

  void _receive() {
    for (var datagram = _socket.receive(); datagram != null; datagram = _socket.receive()) {
      final data = datagram.data;
      if (data.length < 8 + 4 + Ocb.tagLength || data[0] & 0x80 == 0) continue;
      final nonce = Uint8List.sublistView(data, 0, 8);
      final plaintext = _ocb.decrypt(_fullNonce(nonce), Uint8List.sublistView(data, 8));
      if (plaintext == null) continue;
      final seq = ByteData.sublistView(nonce).getUint64(0) & 0x7fffffffffffffff;
      if (seq >= _expectedSeq) {
        _expectedSeq = seq + 1;
        final timestamp = plaintext[0] << 8 | plaintext[1];
        if (timestamp != noTimestamp) {
          _savedTimestamp = timestamp;
          _savedAt = _clock.elapsedMilliseconds;
        }
      }
      try {
        final whole = _assembly.add(Uint8List.sublistView(plaintext, 4));
        if (whole != null) _apply(decodeInstruction(whole));
      } on FormatException {
        continue;
      }
      if (!_firstReply.isCompleted) _firstReply.complete();
    }
  }

  void _apply(TransportInstruction instruction) {
    final ack = instruction.ackNum;
    if (ack > _userAcked && ack <= _userNum) {
      _userAcked = ack;
      _pending.removeWhere((event) => event.$1 <= ack);
    }
    if (instruction.newNum != _hostNum && instruction.oldNum == _hostNum) {
      for (final text in hostBytes(instruction.diff)) {
        _output.add(text);
      }
      _hostNum = instruction.newNum;
    }
    _ackRequestedAt ??= _clock.elapsedMilliseconds;
    if (_hostNum == moshShutdownNum) {
      for (var i = 0; i < 3; i++) {
        _send();
      }
      _finish(0);
    }
  }

  void _finish(int? exitCode) {
    if (_done.isCompleted) return;
    _exitCode = exitCode;
    _timer?.cancel();
    _socket.close();
    unawaited(_output.close());
    _done.complete();
  }

  static Uint8List _fullNonce(Uint8List nonce) => Uint8List(12)..setRange(4, 12, nonce);
}
