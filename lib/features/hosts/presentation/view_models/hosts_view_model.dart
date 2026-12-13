import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../keys/application/keys_providers.dart';
import '../../../vault/application/vault_providers.dart';
import '../../application/hosts_providers.dart';
import '../../application/use_cases/load_host_list.dart';

/// Identity id to username, for hosts that take their user from an identity.
final identityUsernamesProvider = FutureProvider<Map<String, String>>((ref) async {
  ref.watch(vaultRevisionProvider);
  return switch (await ref.watch(identityRepositoryProvider).getAll()) {
    Ok(value: final identities) => {for (final identity in identities) identity.id: identity.username},
    Err() => const {},
  };
});

final hostsViewModelProvider = AsyncNotifierProvider<HostsViewModel, List<HostSection>>(HostsViewModel.new);

class HostsViewModel extends AsyncNotifier<List<HostSection>> {
  @override
  Future<List<HostSection>> build() async {
    ref.watch(vaultRevisionProvider);
    return switch (await ref.watch(loadHostListProvider)()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<Failure?> delete(String id) async {
    final result = await ref.read(deleteHostProvider)(id);
    ref.invalidateSelf();
    return switch (result) {
      Ok() => null,
      Err(:final failure) => failure,
    };
  }
}
