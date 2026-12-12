import '../../../../core/result.dart';
import '../entities/known_host.dart';

abstract interface class KnownHostRepository {
  Future<Result<KnownHost?>> find(String address, int port);

  Future<Result<void>> save(KnownHost knownHost);
}
