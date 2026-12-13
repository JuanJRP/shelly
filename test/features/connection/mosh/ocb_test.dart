import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/connection/infrastructure/mosh/ocb.dart';

Uint8List hex(String s) =>
    Uint8List.fromList([for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)]);

void main() {
  final ocb = Ocb(Uint8List.fromList(List.generate(16, (i) => i)));
  Uint8List bytes(int n) => Uint8List.fromList(List.generate(n, (i) => i));

  // Reference values from the Python cryptography package (AESOCB3).
  final vectors = [
    ('000000000102030405060708', bytes(0), '03080a7678ff57998d0938230fb42450'),
    ('000000000000000000000000', bytes(8), '2b37d6a4ac18e7088b6c150f728c170b35687d36bc53ba66'),
    ('00000000ffffffffffffffff', bytes(16), '26cf64a2b0b9902ebaf2a8df7fca67c14358d139830309d96d793672b93f5068'),
    (
      '000000008000000000000005',
      bytes(40),
      'abb64087e1c4de6831eb186db7a4f57fdc2eb2b31423a43c841ed2eeaddd253daae1bb095baeed153bfdd6c04905ebaff40971818f3937f1',
    ),
  ];

  test('matches the reference implementation and decrypts back', () {
    for (final (nonce, plaintext, expected) in vectors) {
      final sealed = ocb.encrypt(hex(nonce), plaintext);
      expect(sealed, hex(expected));
      expect(ocb.decrypt(hex(nonce), sealed), plaintext);
    }
  });

  test('rejects a tampered message', () {
    final sealed = ocb.encrypt(hex(vectors[1].$1), bytes(8))..[3] ^= 1;
    expect(ocb.decrypt(hex(vectors[1].$1), sealed), isNull);
  });
}
