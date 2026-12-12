import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/failure.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/keys/domain/entities/ssh_key.dart';
import 'package:shelly/features/keys/infrastructure/dartssh2_key_tool.dart';

import '../../../support/memory_vault_store.dart';

// Fixtures are throwaway keys made with ssh-keygen; the fingerprints are what `ssh-keygen -lf` printed for them.
String fixture(String name) => File('test/fixtures/keys/$name').readAsStringSync();

String? failedField(Result<Object?> result) => ((result as Err).failure as ValidationFailure).field;

void main() {
  const tool = DartSsh2KeyTool();

  group('read', () {
    test('asks for the passphrase, rejects a wrong one and accepts the right one', () {
      final pem = fixture('ed25519_passphrase');

      expect(failedField(tool.read(pem)), 'passphrase');
      expect(failedField(tool.read(pem, passphrase: 'otra')), 'passphrase');

      final key = okValue(tool.read(pem, passphrase: 'secreto'));
      expect(key.type, KeyType.ed25519);
      expect(key.fingerprint, 'SHA256:mul2NTfLYpBOX5pelPlIbvpOK2qHTzwojIKXfLQaCbA');
      expect(key.privateKey, isNot(contains('aes256')));
      expect(okValue(tool.read(key.privateKey)).fingerprint, key.fingerprint);
    });

    test('reads a PKCS#1 RSA key with passphrase', () {
      final key = okValue(tool.read(fixture('rsa_pkcs1_passphrase'), passphrase: 'secreto'));

      expect(key.type, KeyType.rsa);
      expect(key.fingerprint, 'SHA256:MgoEGMTIw/C0xHD8mGTHYZNgqG/E9JWQCbckrLzI7pQ');
      expect(okValue(tool.read(key.privateKey)).fingerprint, key.fingerprint);
    });

    test('reads an ECDSA key without passphrase', () {
      final key = okValue(tool.read(fixture('ecdsa')));

      expect(key.type, KeyType.ecdsa);
      expect(key.fingerprint, 'SHA256:rh66XHvqfLbuN0rp9tuPowwu0PVhzrnwvm3b63+Qn5c');
      expect(key.publicKey, startsWith('ecdsa-sha2-nistp256 AAAA'));
    });

    test('rejects text that is not a key', () {
      expect(failedField(tool.read('hola')), 'key');
    });
  });

  for (final type in [KeyType.ed25519, KeyType.ecdsa]) {
    test('generates a ${type.label} key that reads back to the same public key', () async {
      final key = okValue(await tool.generate(type, 'shelly'));

      expect(key.type, type);
      expect(okValue(tool.read(key.privateKey)).publicKey, key.publicKey);
    });
  }

  test('generates an RSA 4096 key', () async {
    final key = okValue(await tool.generate(KeyType.rsa, 'shelly'));

    expect(key.type, KeyType.rsa);
    expect(key.publicKey, startsWith('ssh-rsa AAAA'));
    expect(okValue(tool.read(key.privateKey)).publicKey, key.publicKey);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
