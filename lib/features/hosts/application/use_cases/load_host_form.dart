import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../domain/entities/group.dart';
import '../../domain/entities/host.dart';
import '../../domain/repositories/group_repository.dart';
import '../../domain/repositories/host_repository.dart';

typedef HostForm = ({Host? host, List<Group> groups});

class LoadHostForm {
  const LoadHostForm(this._hosts, this._groups);

  final HostRepository _hosts;
  final GroupRepository _groups;

  Future<Result<HostForm>> call(String? hostId) async {
    switch ((await _hosts.getAll(), await _groups.getAll())) {
      case (Ok(value: final hosts), Ok(value: final groups)):
        final host = hosts.where((h) => h.id == hostId).firstOrNull;
        if (hostId != null && host == null) {
          return Err(StorageFailure('Host $hostId not found'));
        }
        return Ok((
          host: host,
          groups: [...groups]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
        ));
      case (Err(:final failure), _) || (_, Err(:final failure)):
        return Err(failure);
    }
  }
}
