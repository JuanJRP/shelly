import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

Uint8List pktLine(String line) {
  final payload = utf8.encode(line);
  return Uint8List.fromList([...ascii.encode((payload.length + 4).toRadixString(16).padLeft(4, '0')), ...payload]);
}

final flushPkt = ascii.encode('0000');

/// Pulls exact byte counts out of a stream that arrives in arbitrary chunks.
class ByteReader {
  ByteReader(Stream<Uint8List> stream) {
    _subscription = stream.listen(
      (chunk) {
        _buffer.add(chunk);
        _wake();
      },
      onDone: () {
        _closed = true;
        _wake();
      },
      onError: (Object _) {
        _closed = true;
        _wake();
      },
    );
  }

  late final StreamSubscription<Uint8List> _subscription;
  final _buffer = BytesBuilder();
  var _closed = false;
  Completer<void>? _waiting;

  void _wake() {
    _waiting?.complete();
    _waiting = null;
  }

  Future<void> _waitFor(int count) async {
    while (_buffer.length < count && !_closed) {
      await (_waiting = Completer<void>()).future;
    }
  }

  Future<Uint8List> read(int count) async {
    await _waitFor(count);
    if (_buffer.length < count) throw const FormatException('connection closed early');
    final all = _buffer.takeBytes();
    _buffer.add(Uint8List.sublistView(all, count));
    return Uint8List.sublistView(all, 0, count);
  }

  /// Null for a flush packet.
  Future<String?> readPktLine() async {
    final length = int.parse(ascii.decode(await read(4)), radix: 16);
    if (length == 0) return null;
    return utf8.decode(await read(length - 4), allowMalformed: true);
  }

  Future<Uint8List> readToEnd() async {
    await _waitFor(1 << 62);
    return _buffer.takeBytes();
  }

  Future<void> cancel() => _subscription.cancel();
}

typedef RefAdvertisement = ({Map<String, String> refs, Set<String> capabilities, String? headTarget});

Future<RefAdvertisement> readAdvertisement(ByteReader reader) async {
  final refs = <String, String>{};
  final capabilities = <String>{};
  String? headTarget;
  for (String? line; (line = await reader.readPktLine()) != null;) {
    var text = line!.trimRight();
    final nul = text.indexOf('\x00');
    if (nul >= 0) {
      for (final capability in text.substring(nul + 1).split(' ')) {
        capabilities.add(capability);
        if (capability.startsWith('symref=HEAD:')) headTarget = capability.substring('symref=HEAD:'.length);
      }
      text = text.substring(0, nul);
    }
    final space = text.indexOf(' ');
    final name = text.substring(space + 1);
    if (name != 'capabilities^{}') refs[name] = text.substring(0, space);
  }
  return (refs: refs, capabilities: capabilities, headTarget: headTarget);
}
