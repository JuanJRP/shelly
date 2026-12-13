import 'package:freezed_annotation/freezed_annotation.dart';

part 'ssh_key.freezed.dart';

enum KeyType {
  ed25519('Ed25519'),
  ecdsa('ECDSA'),
  rsa('RSA');

  const KeyType(this.label);

  final String label;
}

/// [privateKey] is kept unencrypted in OpenSSH PEM form: the vault around it is what protects it.
@freezed
abstract class SshKey with _$SshKey {
  const factory SshKey({
    required String id,
    required String name,
    required KeyType type,
    required String publicKey,
    required String privateKey,
    required String fingerprint,

    /// Offered on every connection and to servers with agent forwarding, like a key added with `ssh-add`.
    @Default(false) bool inAgent,

    /// An OpenSSH user certificate for this key, the text of the `*-cert.pub` that `ssh-keygen -s` writes.
    String? certificate,
  }) = _SshKey;
}
