import '../../../../core/result.dart';
import '../entities/ssh_key.dart';

abstract interface class SshKeyRepository {
  Future<Result<List<SshKey>>> getAll();

  Future<Result<void>> save(SshKey key);

  Future<Result<void>> delete(String id);
}
