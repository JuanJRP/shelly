import 'dart:io';
import 'dart:typed_data';
import '../../../../core/i18n.dart';

/// Mosh wire format as in mobile-shell/mosh `src/network` and `src/protobufs`. Numbers are uint64 on the wire;
/// Dart's int holds them as two's complement, so the shutdown state number 2^64-1 reads as -1.
const moshProtocolVersion = 2;
const moshShutdownNum = -1;
const noTimestamp = 0xffff;

/// One field of a protobuf message: varints as int, length-delimited fields as bytes.
typedef ProtoField = ({int number, Object value});

class ProtoWriter {
  final _bytes = BytesBuilder(copy: false);

  void varint(int field, int value) {
    _raw(field << 3);
    _raw(value);
  }

  void bytes(int field, List<int> value) {
    _raw(field << 3 | 2);
    _raw(value.length);
    _bytes.add(value);
  }

  void _raw(int value) {
    while (value & ~0x7f != 0) {
      _bytes.addByte(value & 0x7f | 0x80);
      value >>>= 7;
    }
    _bytes.addByte(value);
  }

  Uint8List toBytes() => _bytes.takeBytes();
}

List<ProtoField> readProto(Uint8List data) {
  final fields = <ProtoField>[];
  var at = 0;
  int raw() {
    var value = 0;
    for (var shift = 0; ; shift += 7) {
      if (at >= data.length || shift > 63) throw FormatException(tr('Mensaje Mosh cortado'));
      final byte = data[at++];
      value |= (byte & 0x7f) << shift;
      if (byte & 0x80 == 0) return value;
    }
  }

  while (at < data.length) {
    final key = raw();
    final number = key >>> 3;
    switch (key & 7) {
      case 0:
        fields.add((number: number, value: raw()));
      case 2:
        final length = raw();
        if (at + length > data.length) throw FormatException(tr('Mensaje Mosh cortado'));
        fields.add((number: number, value: Uint8List.sublistView(data, at, at + length)));
        at += length;
      case 1:
        at += 8;
      case 5:
        at += 4;
      default:
        throw FormatException(tr('Mensaje Mosh desconocido'));
    }
  }
  return fields;
}

typedef TransportInstruction = ({int oldNum, int newNum, int ackNum, int throwawayNum, Uint8List diff});

Uint8List encodeInstruction(TransportInstruction instruction) {
  final writer = ProtoWriter()
    ..varint(1, moshProtocolVersion)
    ..varint(2, instruction.oldNum)
    ..varint(3, instruction.newNum)
    ..varint(4, instruction.ackNum)
    ..varint(5, instruction.throwawayNum);
  if (instruction.diff.isNotEmpty) writer.bytes(6, instruction.diff);
  return zlib.encode(writer.toBytes()) as Uint8List;
}

TransportInstruction decodeInstruction(Uint8List compressed) {
  var version = 0, oldNum = 0, newNum = 0, ackNum = 0, throwawayNum = 0;
  var diff = Uint8List(0);
  for (final field in readProto(Uint8List.fromList(zlib.decode(compressed)))) {
    switch (field) {
      case (number: 1, value: final int v):
        version = v;
      case (number: 2, value: final int v):
        oldNum = v;
      case (number: 3, value: final int v):
        newNum = v;
      case (number: 4, value: final int v):
        ackNum = v;
      case (number: 5, value: final int v):
        throwawayNum = v;
      case (number: 6, value: final Uint8List v):
        diff = v;
    }
  }
  if (version != moshProtocolVersion) throw FormatException(tr('Versión de Mosh distinta ({0})', [version]));
  return (oldNum: oldNum, newNum: newNum, ackNum: ackNum, throwawayNum: throwawayNum, diff: diff);
}

sealed class UserEvent {
  const UserEvent();
}

final class Keystrokes extends UserEvent {
  const Keystrokes(this.keys);

  final List<int> keys;
}

final class Resize extends UserEvent {
  const Resize(this.columns, this.rows);

  final int columns;
  final int rows;
}

/// ClientBuffers.UserMessage: each event is an Instruction carrying the keystroke (2) or resize (3) extension.
Uint8List encodeUserMessage(Iterable<UserEvent> events) {
  final message = ProtoWriter();
  for (final event in events) {
    final instruction = ProtoWriter();
    switch (event) {
      case Keystrokes(:final keys):
        instruction.bytes(2, (ProtoWriter()..bytes(4, keys)).toBytes());
      case Resize(:final columns, :final rows):
        instruction.bytes(
          3,
          (ProtoWriter()
                ..varint(5, columns)
                ..varint(6, rows))
              .toBytes(),
        );
    }
    message.bytes(1, instruction.toBytes());
  }
  return message.toBytes();
}

/// The terminal output inside a HostBuffers.HostMessage; resize and echo-ack instructions are skipped.
List<Uint8List> hostBytes(Uint8List hostMessage) => [
  for (final instruction in readProto(hostMessage))
    if (instruction case (number: 1, value: final Uint8List body))
      for (final extension in readProto(body))
        if (extension case (number: 2, value: final Uint8List hostBytes))
          for (final field in readProto(hostBytes))
            if (field case (number: 4, value: final Uint8List text)) text,
];

/// 8-byte id, then the fragment number with the top bit marking the last one.
Uint8List encodeFragment(int id, int number, bool last, List<int> contents) {
  final header = ByteData(10)
    ..setUint64(0, id)
    ..setUint16(8, (last ? 0x8000 : 0) | number);
  return (BytesBuilder(copy: false)
        ..add(header.buffer.asUint8List())
        ..add(contents))
      .takeBytes();
}

/// Joins the fragments of one instruction; a fragment with a new id starts over, as in mosh.
class FragmentAssembly {
  int? _id;
  final _parts = <int, Uint8List>{};
  int? _total;

  /// The whole compressed instruction once its last missing fragment arrives.
  Uint8List? add(Uint8List fragment) {
    if (fragment.length < 10) throw FormatException(tr('Fragmento Mosh cortado'));
    final header = ByteData.sublistView(fragment, 0, 10);
    final id = header.getUint64(0);
    final combined = header.getUint16(8);
    final number = combined & 0x7fff;
    if (id != _id) {
      _id = id;
      _parts.clear();
      _total = null;
    }
    _parts[number] = Uint8List.sublistView(fragment, 10);
    if (combined & 0x8000 != 0) _total = number + 1;
    final total = _total;
    if (total == null || _parts.length != total || _parts.keys.any((n) => n >= total)) return null;
    final whole = BytesBuilder(copy: false);
    for (var i = 0; i < total; i++) {
      whole.add(_parts[i]!);
    }
    _id = null;
    _parts.clear();
    _total = null;
    return whole.takeBytes();
  }
}
