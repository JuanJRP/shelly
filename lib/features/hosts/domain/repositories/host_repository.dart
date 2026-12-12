import '../../../../core/result.dart';
import '../entities/host.dart';

abstract interface class HostRepository {
  Future<Result<List<Host>>> getAll();

  Future<Result<void>> save(Host host);

  Future<Result<void>> delete(String id);
}
