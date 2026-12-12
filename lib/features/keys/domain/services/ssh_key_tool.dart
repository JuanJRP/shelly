import '../../../../core/result.dart';
import '../entities/ssh_key.dart';

typedef KeyMaterial = ({KeyType type, String publicKey, String privateKey, String fingerprint});

abstract interface class SshKeyTool {
  Future<Result<KeyMaterial>> generate(KeyType type, String comment);

  /// Fails with a `ValidationFailure` on field `passphrase` when [pem] is encrypted and [passphrase] is
  /// missing or wrong, and on field `key` when [pem] is not a supported private key.
  Result<KeyMaterial> read(String pem, {String? passphrase});
}
