import '../../../../core/failure.dart';
import '../../../../core/id.dart';
import '../../../../core/result.dart';
import '../../domain/entities/group.dart';
import '../../domain/repositories/group_repository.dart';
import '../../../../core/i18n.dart';

class CreateGroup {
  const CreateGroup(this._groups);

  final GroupRepository _groups;

  Future<Result<Group>> call(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return Err(ValidationFailure(tr('Escribe un nombre para el grupo'), field: 'name'));
    }
    final group = Group(id: newId(), name: trimmed);
    return switch (await _groups.save(group)) {
      Ok() => Ok(group),
      Err(:final failure) => Err(failure),
    };
  }
}
