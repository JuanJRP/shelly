import '../../../../core/result.dart';
import '../entities/identity.dart';

abstract interface class IdentityRepository {
  Future<Result<List<Identity>>> getAll();

  Future<Result<void>> save(Identity identity);

  Future<Result<void>> delete(String id);
}
