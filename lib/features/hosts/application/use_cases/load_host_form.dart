import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../domain/entities/group.dart';
import '../../domain/entities/host.dart';
import '../../domain/repositories/group_repository.dart';
import '../../domain/repositories/host_repository.dart';
import '../../../keys/domain/entities/identity.dart';
import '../../../keys/domain/repositories/identity_repository.dart';

/// [jumpHosts] are every other host, the ones this one can connect through.
typedef HostForm = ({Host? host, List<Group> groups, List<Identity> identities, List<Host> jumpHosts});

class LoadHostForm {
  const LoadHostForm(this._hosts, this._groups, this._identities);

  final HostRepository _hosts;
  final GroupRepository _groups;
  final IdentityRepository _identities;

  Future<Result<HostForm>> call(String? hostId) async {
    switch ((await _hosts.getAll(), await _groups.getAll(), await _identities.getAll())) {
      case (Ok(value: final hosts), Ok(value: final groups), Ok(value: final identities)):
        final host = hosts.where((h) => h.id == hostId).firstOrNull;
        if (hostId != null && host == null) {
          return Err(StorageFailure('Host $hostId not found'));
        }
        int byName(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());
        return Ok((
          host: host,
          groups: [...groups]..sort((a, b) => byName(a.name, b.name)),
          identities: [...identities]..sort((a, b) => byName(a.name, b.name)),
          jumpHosts: [
            for (final other in hosts)
              if (other.id != hostId) other,
          ]..sort((a, b) => byName(a.alias, b.alias)),
        ));
      case (Err(:final failure), _, _) || (_, Err(:final failure), _) || (_, _, Err(:final failure)):
        return Err(failure);
    }
  }
}
