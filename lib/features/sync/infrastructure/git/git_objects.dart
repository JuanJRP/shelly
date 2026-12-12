import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pointycastle/digests/sha1.dart';

enum GitObjectType {
  commit(1),
  tree(2),
  blob(3);

  const GitObjectType(this.code);

  final int code;
}

typedef GitObject = ({GitObjectType type, Uint8List data});

typedef TreeEntry = ({String mode, String name, String sha});

const zeroSha = '0000000000000000000000000000000000000000';

String hex(List<int> bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List unhex(String sha) =>
    Uint8List.fromList([for (var i = 0; i < sha.length; i += 2) int.parse(sha.substring(i, i + 2), radix: 16)]);

String objectSha(GitObject object) {
  final header = ascii.encode('${object.type.name} ${object.data.length}\x00');
  return hex(SHA1Digest().process(Uint8List.fromList([...header, ...object.data])));
}

String? commitTree(GitObject commit) => _header(commit, 'tree');

String? commitParent(GitObject commit) => _header(commit, 'parent');

DateTime commitTime(GitObject commit) {
  final committer = _header(commit, 'committer') ?? '';
  final seconds = int.tryParse(committer.split(' ').reversed.skip(1).firstOrNull ?? '') ?? 0;
  return DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true).toLocal();
}

String? _header(GitObject commit, String name) {
  for (final line in utf8.decode(commit.data, allowMalformed: true).split('\n')) {
    if (line.isEmpty) return null;
    if (line.startsWith('$name ')) return line.substring(name.length + 1);
  }
  return null;
}

List<TreeEntry> parseTree(Uint8List data) {
  final entries = <TreeEntry>[];
  var i = 0;
  while (i < data.length) {
    final space = data.indexOf(0x20, i);
    final nul = data.indexOf(0, space);
    entries.add((
      mode: ascii.decode(data.sublist(i, space)),
      name: utf8.decode(data.sublist(space + 1, nul)),
      sha: hex(data.sublist(nul + 1, nul + 21)),
    ));
    i = nul + 21;
  }
  return entries;
}

/// Git sorts tree entries by name, comparing directories as if their name ended in `/`.
GitObject buildTree(List<TreeEntry> entries) {
  String key(TreeEntry e) => e.mode == '40000' ? '${e.name}/' : e.name;
  final sorted = [...entries]..sort((a, b) => _compareBytes(utf8.encode(key(a)), utf8.encode(key(b))));
  final bytes = BytesBuilder();
  for (final entry in sorted) {
    bytes
      ..add(ascii.encode('${entry.mode} '))
      ..add(utf8.encode(entry.name))
      ..addByte(0)
      ..add(unhex(entry.sha));
  }
  return (type: GitObjectType.tree, data: bytes.toBytes());
}

GitObject buildCommit({required String tree, String? parent, required String message, required DateTime time}) {
  final seconds = time.toUtc().millisecondsSinceEpoch ~/ 1000;
  const who = 'Shelly <shelly@users.noreply.local>';
  final text = StringBuffer('tree $tree\n');
  if (parent != null) text.write('parent $parent\n');
  text
    ..write('author $who $seconds +0000\n')
    ..write('committer $who $seconds +0000\n\n')
    ..write('$message\n');
  return (type: GitObjectType.commit, data: utf8.encode(text.toString()));
}

int _compareBytes(List<int> a, List<int> b) {
  for (var i = 0; i < a.length && i < b.length; i++) {
    if (a[i] != b[i]) return a[i] - b[i];
  }
  return a.length - b.length;
}

/// A pack without deltas; the receiving side indexes it as is.
Uint8List buildPack(List<GitObject> objects) {
  final bytes = BytesBuilder()
    ..add(ascii.encode('PACK'))
    ..add(_uint32(2))
    ..add(_uint32(objects.length));
  for (final object in objects) {
    var size = object.data.length;
    var byte = (object.type.code << 4) | (size & 0x0f);
    size >>= 4;
    while (size > 0) {
      bytes.addByte(byte | 0x80);
      byte = size & 0x7f;
      size >>= 7;
    }
    bytes
      ..addByte(byte)
      ..add(zlib.encode(object.data));
  }
  final body = bytes.toBytes();
  return Uint8List.fromList([...body, ...SHA1Digest().process(body)]);
}

List<int> _uint32(int value) => [value >> 24 & 0xff, value >> 16 & 0xff, value >> 8 & 0xff, value & 0xff];

/// Every object in [pack] by SHA-1, with deltas resolved.
Map<String, GitObject> parsePack(Uint8List pack) {
  if (pack.length < 32 || ascii.decode(pack.sublist(0, 4)) != 'PACK') throw const FormatException('not a pack');
  final count = ByteData.sublistView(pack).getUint32(8);
  final byOffset = <int, GitObject>{};
  final bySha = <String, GitObject>{};
  final pendingRefDeltas = <(String, Uint8List, int)>[];
  var offset = 12;

  for (var n = 0; n < count; n++) {
    final start = offset;
    var byte = pack[offset++];
    final typeCode = (byte >> 4) & 7;
    var size = byte & 0x0f;
    var shift = 4;
    while (byte & 0x80 != 0) {
      byte = pack[offset++];
      size |= (byte & 0x7f) << shift;
      shift += 7;
    }

    int? baseOffset;
    String? baseSha;
    if (typeCode == 6) {
      byte = pack[offset++];
      var distance = byte & 0x7f;
      while (byte & 0x80 != 0) {
        byte = pack[offset++];
        distance = ((distance + 1) << 7) | (byte & 0x7f);
      }
      baseOffset = start - distance;
    } else if (typeCode == 7) {
      baseSha = hex(pack.sublist(offset, offset + 20));
      offset += 20;
    }

    final (data, next) = _inflateAt(pack, offset, size);
    offset = next;

    if (baseOffset != null) {
      final base = byOffset[baseOffset] ?? (throw const FormatException('delta base missing'));
      _store(byOffset, bySha, start, (type: base.type, data: applyDelta(base.data, data)));
    } else if (baseSha != null) {
      final base = bySha[baseSha];
      if (base == null) {
        pendingRefDeltas.add((baseSha, data, start));
      } else {
        _store(byOffset, bySha, start, (type: base.type, data: applyDelta(base.data, data)));
      }
    } else {
      final type = GitObjectType.values.firstWhere(
        (t) => t.code == typeCode,
        orElse: () => throw FormatException('unsupported object type $typeCode'),
      );
      _store(byOffset, bySha, start, (type: type, data: data));
    }
  }

  while (pendingRefDeltas.isNotEmpty) {
    final before = pendingRefDeltas.length;
    pendingRefDeltas.removeWhere((pending) {
      final (baseSha, delta, start) = pending;
      final base = bySha[baseSha];
      if (base == null) return false;
      _store(byOffset, bySha, start, (type: base.type, data: applyDelta(base.data, delta)));
      return true;
    });
    if (pendingRefDeltas.length == before) throw const FormatException('delta base missing');
  }
  return bySha;
}

void _store(Map<int, GitObject> byOffset, Map<String, GitObject> bySha, int offset, GitObject object) {
  byOffset[offset] = object;
  bySha[objectSha(object)] = object;
}

/// Pack entries are bare zlib streams with no stored length. The decoder ignores trailing bytes, so the
/// data comes out first; the stream then ends right after the Adler-32 of that data.
(Uint8List, int) _inflateAt(Uint8List pack, int offset, int size) {
  final data = Uint8List.fromList(zlib.decode(Uint8List.sublistView(pack, offset)));
  if (data.length != size) throw const FormatException('object size mismatch');
  final checksum = _uint32(_adler32(data));
  for (var end = offset + 2; end + 4 <= pack.length; end++) {
    if (pack[end] == checksum[0] &&
        pack[end + 1] == checksum[1] &&
        pack[end + 2] == checksum[2] &&
        pack[end + 3] == checksum[3]) {
      try {
        if (zlib.decode(Uint8List.sublistView(pack, offset, end + 4)).length == size) return (data, end + 4);
      } on FormatException {
        continue;
      }
    }
  }
  throw const FormatException('zlib stream end not found');
}

int _adler32(List<int> data) {
  var a = 1;
  var b = 0;
  for (final byte in data) {
    a = (a + byte) % 65521;
    b = (b + a) % 65521;
  }
  return (b << 16) | a;
}

Uint8List applyDelta(Uint8List base, Uint8List delta) {
  var i = 0;
  int varint() {
    var value = 0;
    var shift = 0;
    int byte;
    do {
      byte = delta[i++];
      value |= (byte & 0x7f) << shift;
      shift += 7;
    } while (byte & 0x80 != 0);
    return value;
  }

  if (varint() != base.length) throw const FormatException('delta base size mismatch');
  final out = BytesBuilder(copy: false);
  final targetSize = varint();
  while (i < delta.length) {
    final op = delta[i++];
    if (op & 0x80 != 0) {
      var copyOffset = 0;
      var copySize = 0;
      for (var bit = 0; bit < 4; bit++) {
        if (op & (1 << bit) != 0) copyOffset |= delta[i++] << (8 * bit);
      }
      for (var bit = 0; bit < 3; bit++) {
        if (op & (1 << (4 + bit)) != 0) copySize |= delta[i++] << (8 * bit);
      }
      if (copySize == 0) copySize = 0x10000;
      out.add(Uint8List.sublistView(base, copyOffset, copyOffset + copySize));
    } else if (op != 0) {
      out.add(Uint8List.sublistView(delta, i, i + op));
      i += op;
    } else {
      throw const FormatException('invalid delta opcode');
    }
  }
  final result = out.toBytes();
  if (result.length != targetSize) throw const FormatException('delta result size mismatch');
  return result;
}
