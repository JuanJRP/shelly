import 'package:freezed_annotation/freezed_annotation.dart';

part 'snippet.freezed.dart';

@freezed
abstract class Snippet with _$Snippet {
  const factory Snippet({
    required String id,
    required String name,
    required String command,
    @Default(false) bool runOnConnect,
  }) = _Snippet;
}
