import '../../../../core/result.dart';
import '../entities/group.dart';

abstract interface class GroupRepository {
  Future<Result<List<Group>>> getAll();

  Future<Result<void>> save(Group group);
}
