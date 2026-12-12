import 'package:freezed_annotation/freezed_annotation.dart';

part 'group.freezed.dart';

/// [username], [identityId] and [startupCommand] apply to the group's hosts that leave them empty.
@freezed
abstract class Group with _$Group {
  const factory Group({
    required String id,
    required String name,
    String? username,
    String? identityId,
    String? startupCommand,
  }) = _Group;
}
