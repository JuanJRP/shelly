import 'package:freezed_annotation/freezed_annotation.dart';

part 'identity.freezed.dart';

/// A username plus how to authenticate: a key, a saved password, both, or neither (the password is asked).
@freezed
abstract class Identity with _$Identity {
  const factory Identity({
    required String id,
    required String name,
    required String username,
    String? keyId,
    String? password,
  }) = _Identity;
}
