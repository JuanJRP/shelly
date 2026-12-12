import 'package:freezed_annotation/freezed_annotation.dart';

part 'identity.freezed.dart';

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
