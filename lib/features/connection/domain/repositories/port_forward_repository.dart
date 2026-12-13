import '../../../../core/result.dart';
import '../entities/port_forward_rule.dart';

abstract interface class PortForwardRepository {
  Future<Result<List<PortForwardRule>>> getAll();

  Future<Result<void>> save(PortForwardRule rule);

  Future<Result<void>> delete(String id);
}
