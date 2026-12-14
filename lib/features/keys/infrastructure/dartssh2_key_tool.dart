import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart' show Ed25519;
import 'package:dartssh2/dartssh2.dart';
import 'package:pointycastle/export.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../domain/entities/ssh_key.dart';
import '../domain/services/ssh_key_tool.dart';
import '../../../core/i18n.dart';

class DartSsh2KeyTool implements SshKeyTool {
  const DartSsh2KeyTool();

  @override
  Future<Result<KeyMaterial>> generate(KeyType type, String comment) async {
    // RSA 4096 takes seconds in pure Dart; keep it off the UI isolate.
    final pem = await Isolate.run(() => _generatePem(type, comment));
    return read(pem);
  }

  @override
  Result<KeyMaterial> read(String pem, {String? passphrase}) {
    final SSHKeyPair pair;
    try {
      if (SSHKeyPair.isEncryptedPem(pem) && (passphrase == null || passphrase.isEmpty)) {
        return Err(ValidationFailure(tr('Esta clave está protegida con passphrase'), field: 'passphrase'));
      }
      pair = SSHKeyPair.fromPem(pem, passphrase).first;
    } on SSHKeyDecryptError {
      return Err(ValidationFailure(tr('La passphrase no es correcta'), field: 'passphrase'));
    } on SSHKeyDecodeError {
      return Err(ValidationFailure(tr('No es una clave privada válida'), field: 'key'));
    } on UnsupportedError {
      return Err(ValidationFailure(tr('Este tipo de clave no está soportado'), field: 'key'));
    }

    final type = switch (pair.name) {
      'ssh-ed25519' => KeyType.ed25519,
      'ssh-rsa' => KeyType.rsa,
      final name when name.startsWith('ecdsa-') => KeyType.ecdsa,
      _ => null,
    };
    if (type == null) {
      return Err(ValidationFailure(tr('Este tipo de clave no está soportado'), field: 'key'));
    }

    final publicBlob = pair.toPublicKey().encode();
    final digest = SHA256Digest().process(publicBlob);
    return Ok((
      type: type,
      publicKey: '${pair.name} ${base64.encode(publicBlob)}',
      privateKey: pair.toPem(),
      fingerprint: 'SHA256:${base64.encode(digest).replaceAll('=', '')}',
    ));
  }
}

Future<String> _generatePem(KeyType type, String comment) async {
  switch (type) {
    case KeyType.ed25519:
      final pair = await Ed25519().newKeyPair();
      final seed = await pair.extractPrivateKeyBytes();
      final public = (await pair.extractPublicKey()).bytes;
      // OpenSSH stores the 32-byte seed followed by the public key.
      return OpenSSHEd25519KeyPair(
        Uint8List.fromList(public),
        Uint8List.fromList([...seed, ...public]),
        comment,
      ).toPem();
    case KeyType.ecdsa:
      final generator = ECKeyGenerator()
        ..init(ParametersWithRandom(ECKeyGeneratorParameters(ECCurve_secp256r1()), _secureRandom()));
      final pair = generator.generateKeyPair();
      final public = pair.publicKey;
      final private = pair.privateKey;
      return OpenSSHEcdsaKeyPair('nistp256', public.Q!.getEncoded(false), private.d!, comment).toPem();
    case KeyType.rsa:
      final generator = RSAKeyGenerator()
        ..init(ParametersWithRandom(RSAKeyGeneratorParameters(BigInt.from(65537), 4096, 64), _secureRandom()));
      final private = generator.generateKeyPair().privateKey;
      final p = private.p!;
      final q = private.q!;
      return OpenSSHRsaKeyPair(
        private.modulus!,
        private.publicExponent!,
        private.privateExponent!,
        q.modInverse(p),
        p,
        q,
        comment,
      ).toPem();
  }
}

SecureRandom _secureRandom() {
  final seed = Random.secure();
  return FortunaRandom()..seed(KeyParameter(Uint8List.fromList(List.generate(32, (_) => seed.nextInt(256)))));
}
