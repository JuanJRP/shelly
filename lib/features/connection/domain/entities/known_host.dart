import 'package:freezed_annotation/freezed_annotation.dart';

part 'known_host.freezed.dart';

@freezed
abstract class KnownHost with _$KnownHost {
  const factory KnownHost({
    required String address,
    required int port,
    required String keyType,
    required String fingerprint,
  }) = _KnownHost;
}
