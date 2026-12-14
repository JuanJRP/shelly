import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../domain/entities/port_forward_rule.dart';
import '../../domain/services/ssh_connector.dart';
import '../../../../core/i18n.dart';

const _iac = 255, _dont = 254, _do = 253, _wont = 252, _will = 251, _sb = 250, _se = 240;
const _echo = 1, _suppressGoAhead = 3, _terminalType = 24, _windowSize = 31;

/// A Telnet (RFC 854) session. It agrees to the server echoing and suppressing go-ahead, reports the window
/// size (NAWS) and the terminal type, and refuses every other option.
class TelnetSession implements ShellSession {
  TelnetSession._(this._socket, this._columns, this._rows) {
    _socket.listen(
      (data) {
        final text = _parse(data);
        if (text.isNotEmpty) _output.add(text);
      },
      onError: (_) => _finish(),
      // Telnet has no exit status: the server closing the connection is how a logout looks.
      onDone: () {
        _exitCode = 0;
        _finish();
      },
      cancelOnError: true,
    );
  }

  static Future<Result<ShellSession>> connect(
    String address,
    int port, {
    required int columns,
    required int rows,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    try {
      final socket = await Socket.connect(address, port, timeout: timeout);
      socket.setOption(SocketOption.tcpNoDelay, true);
      return Ok(TelnetSession._(socket, columns, rows));
    } on SocketException catch (e) {
      return Err(
        ConnectionFailure(tr('No se pudo conectar a {0}:{1} ({2})', [address, port, e.osError?.message ?? e.message])),
      );
    }
  }

  final Socket _socket;
  final _output = StreamController<List<int>>();
  final _done = Completer<void>();
  int _columns, _rows;
  var _nawsOn = false;

  // Parser state, kept across reads because a command can be split between two of them.
  var _state = 0;
  var _verb = 0;
  final _sub = BytesBuilder();
  var _subIac = false;

  @override
  Stream<List<int>> get output => _output.stream;

  @override
  Future<void> get done => _done.future;

  @override
  int? get exitCode => _exitCode;
  int? _exitCode;

  @override
  void write(List<int> data) {
    final out = BytesBuilder();
    for (var i = 0; i < data.length; i++) {
      final byte = data[i];
      out.addByte(byte);
      if (byte == _iac) out.addByte(_iac);
      // A bare CR must be followed by NUL in the network virtual terminal.
      if (byte == 13 && (i + 1 >= data.length || data[i + 1] != 10)) out.addByte(0);
    }
    _send(out.takeBytes());
  }

  @override
  void resize(int columns, int rows) {
    _columns = columns;
    _rows = rows;
    if (_nawsOn) _sendWindowSize();
  }

  @override
  Future<Result<void>> startForward(PortForwardRule rule) async =>
      Err(ConnectionFailure(tr('Telnet no permite reenvío de puertos')));

  @override
  Future<Duration?> ping() async => null;

  @override
  void close() {
    _socket.destroy();
    _finish();
  }

  void _finish() {
    if (_done.isCompleted) return;
    _done.complete();
    unawaited(_output.close());
  }

  void _send(List<int> bytes) {
    if (_done.isCompleted) return;
    try {
      _socket.add(bytes);
    } on Object {
      _finish();
    }
  }

  Uint8List _parse(List<int> data) {
    final text = BytesBuilder();
    for (final byte in data) {
      switch (_state) {
        case 0:
          if (byte == _iac) {
            _state = 1;
          } else {
            text.addByte(byte);
          }
        case 1:
          if (byte == _iac) {
            text.addByte(_iac);
            _state = 0;
          } else if (byte >= _will && byte <= _dont) {
            _verb = byte;
            _state = 2;
          } else if (byte == _sb) {
            _sub.clear();
            _subIac = false;
            _state = 3;
          } else {
            _state = 0;
          }
        case 2:
          _negotiate(_verb, byte);
          _state = 0;
        case 3:
          if (_subIac) {
            _subIac = false;
            if (byte == _se) {
              _subnegotiation(_sub.takeBytes());
              _state = 0;
            } else {
              _sub.addByte(byte);
            }
          } else if (byte == _iac) {
            _subIac = true;
          } else {
            _sub.addByte(byte);
          }
      }
    }
    return text.takeBytes();
  }

  void _negotiate(int verb, int option) {
    switch (verb) {
      case _will:
        _send([_iac, option == _echo || option == _suppressGoAhead ? _do : _dont, option]);
      case _do:
        if (option == _windowSize) {
          _send([_iac, _will, _windowSize]);
          _nawsOn = true;
          _sendWindowSize();
        } else if (option == _terminalType || option == _suppressGoAhead) {
          _send([_iac, _will, option]);
        } else {
          _send([_iac, _wont, option]);
        }
      case _dont:
        if (option == _windowSize) _nawsOn = false;
        _send([_iac, _wont, option]);
      // WONT needs no answer.
    }
  }

  void _subnegotiation(Uint8List data) {
    // TTYPE SEND
    if (data.length >= 2 && data[0] == _terminalType && data[1] == 1) {
      _send([_iac, _sb, _terminalType, 0, ...'XTERM-256COLOR'.codeUnits, _iac, _se]);
    }
  }

  void _sendWindowSize() {
    final size = [_columns >> 8, _columns & 0xff, _rows >> 8, _rows & 0xff];
    _send([
      _iac,
      _sb,
      _windowSize,
      for (final byte in size) ...(byte == _iac ? [_iac, _iac] : [byte]),
      _iac,
      _se,
    ]);
  }
}
