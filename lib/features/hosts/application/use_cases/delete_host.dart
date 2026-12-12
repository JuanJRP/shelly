import '../../../../core/result.dart';
import '../../domain/repositories/host_repository.dart';

class DeleteHost {
  const DeleteHost(this._hosts);

  final HostRepository _hosts;

  Future<Result<void>> call(String id) => _hosts.delete(id);
}
