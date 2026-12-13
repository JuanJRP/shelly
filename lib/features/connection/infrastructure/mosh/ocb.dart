import 'dart:typed_data';

import 'package:pointycastle/block/aes.dart';
import 'package:pointycastle/api.dart';

/// AES-128-OCB3 (RFC 7253) with a 96-bit nonce, a 128-bit tag and no associated data: the only mode Mosh uses.
class Ocb {
  Ocb(Uint8List key)
    : _encrypt = AESEngine()..init(true, KeyParameter(key)),
      _decrypt = AESEngine()..init(false, KeyParameter(key)) {
    _lStar = _cipher(Uint8List(16));
    _lDollar = _double(_lStar);
    _l.add(_double(_lDollar));
  }

  static const tagLength = 16;

  final AESEngine _encrypt;
  final AESEngine _decrypt;
  late final Uint8List _lStar;
  late final Uint8List _lDollar;
  final _l = <Uint8List>[];

  Uint8List encrypt(Uint8List nonce, Uint8List plaintext) {
    final out = Uint8List(plaintext.length + tagLength);
    final checksum = Uint8List(16);
    final offset = _initialOffset(nonce);
    final full = plaintext.length ~/ 16;
    for (var i = 0; i < full; i++) {
      final block = Uint8List.sublistView(plaintext, i * 16, i * 16 + 16);
      _xorInto(offset, _lAt(_ntz(i + 1)));
      _xorInto(checksum, block);
      final c = _cipher(_xor(block, offset));
      _xorInto(c, offset);
      out.setRange(i * 16, i * 16 + 16, c);
    }
    final rest = plaintext.length - full * 16;
    if (rest > 0) {
      _xorInto(offset, _lStar);
      final pad = _cipher(offset);
      for (var j = 0; j < rest; j++) {
        final p = plaintext[full * 16 + j];
        out[full * 16 + j] = p ^ pad[j];
        checksum[j] ^= p;
      }
      checksum[rest] ^= 0x80;
    }
    out.setRange(plaintext.length, out.length, _tag(checksum, offset));
    return out;
  }

  /// Null when the tag does not match.
  Uint8List? decrypt(Uint8List nonce, Uint8List ciphertext) {
    if (ciphertext.length < tagLength) return null;
    final length = ciphertext.length - tagLength;
    final out = Uint8List(length);
    final checksum = Uint8List(16);
    final offset = _initialOffset(nonce);
    final full = length ~/ 16;
    for (var i = 0; i < full; i++) {
      final block = Uint8List.sublistView(ciphertext, i * 16, i * 16 + 16);
      _xorInto(offset, _lAt(_ntz(i + 1)));
      final p = _decipher(_xor(block, offset));
      _xorInto(p, offset);
      _xorInto(checksum, p);
      out.setRange(i * 16, i * 16 + 16, p);
    }
    final rest = length - full * 16;
    if (rest > 0) {
      _xorInto(offset, _lStar);
      final pad = _cipher(offset);
      for (var j = 0; j < rest; j++) {
        final p = ciphertext[full * 16 + j] ^ pad[j];
        out[full * 16 + j] = p;
        checksum[j] ^= p;
      }
      checksum[rest] ^= 0x80;
    }
    final tag = _tag(checksum, offset);
    var difference = 0;
    for (var j = 0; j < tagLength; j++) {
      difference |= tag[j] ^ ciphertext[length + j];
    }
    return difference == 0 ? out : null;
  }

  Uint8List _tag(Uint8List checksum, Uint8List offset) => _cipher(_xor(_xor(checksum, offset), _lDollar));

  Uint8List _initialOffset(Uint8List nonce) {
    final block = Uint8List(16)
      ..[3] = 1
      ..setRange(4, 16, nonce);
    final bottom = block[15] & 0x3f;
    block[15] &= 0xc0;
    final top = _cipher(block);
    final stretch = Uint8List(24)..setRange(0, 16, top);
    for (var i = 0; i < 8; i++) {
      stretch[16 + i] = top[i] ^ top[i + 1];
    }
    final byteShift = bottom ~/ 8;
    final bitShift = bottom % 8;
    return Uint8List.fromList([
      for (var i = 0; i < 16; i++)
        bitShift == 0
            ? stretch[i + byteShift]
            : ((stretch[i + byteShift] << bitShift) | (stretch[i + byteShift + 1] >> (8 - bitShift))) & 0xff,
    ]);
  }

  Uint8List _lAt(int i) {
    while (_l.length <= i) {
      _l.add(_double(_l.last));
    }
    return _l[i];
  }

  Uint8List _cipher(Uint8List block) {
    final out = Uint8List(16);
    _encrypt.processBlock(block, 0, out, 0);
    return out;
  }

  Uint8List _decipher(Uint8List block) {
    final out = Uint8List(16);
    _decrypt.processBlock(block, 0, out, 0);
    return out;
  }

  static int _ntz(int n) {
    var zeros = 0;
    while (n & 1 == 0) {
      n >>= 1;
      zeros++;
    }
    return zeros;
  }

  static Uint8List _double(Uint8List block) {
    final out = Uint8List(16);
    for (var i = 0; i < 15; i++) {
      out[i] = ((block[i] << 1) | (block[i + 1] >> 7)) & 0xff;
    }
    out[15] = ((block[15] << 1) & 0xff) ^ (block[0] & 0x80 == 0 ? 0 : 0x87);
    return out;
  }

  static Uint8List _xor(Uint8List a, Uint8List b) => Uint8List.fromList([for (var i = 0; i < 16; i++) a[i] ^ b[i]]);

  static void _xorInto(Uint8List target, Uint8List other) {
    for (var i = 0; i < 16; i++) {
      target[i] ^= other[i];
    }
  }
}
