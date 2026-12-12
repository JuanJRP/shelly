import 'package:freezed_annotation/freezed_annotation.dart';

part 'ssh_key.freezed.dart';

enum KeyType { ed25519, ecdsa, rsa }

@freezed
abstract class SshKey with _$SshKey {
  const factory SshKey({
    required String id,
    required String name,
    required KeyType type,
    required String publicKey,
    required String privateKey,
    @Default(false) bool hasPassphrase,
  }) = _SshKey;
}
