import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../../connection/application/connection_providers.dart';
import '../../../connection/application/use_cases/port_forwards.dart';
import '../../../connection/domain/entities/port_forward_rule.dart';
import '../../../vault/application/vault_providers.dart';

final portForwardsViewModelProvider =
    AsyncNotifierProvider.family<PortForwardsViewModel, List<PortForwardRule>, String>(PortForwardsViewModel.new);

class PortForwardsViewModel extends AsyncNotifier<List<PortForwardRule>> {
  PortForwardsViewModel(this.hostId);

  final String hostId;

  @override
  Future<List<PortForwardRule>> build() async {
    ref.watch(vaultRevisionProvider);
    return switch (await ref.watch(loadPortForwardsProvider)(hostId)) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<Result<PortForwardRule>> save(PortForwardDraft draft, {PortForwardRule? existing}) async {
    final result = await ref.read(savePortForwardProvider)(hostId, draft, existing: existing);
    ref.invalidateSelf();
    return result;
  }

  Future<Result<void>> delete(String id) async {
    final result = await ref.read(portForwardRepositoryProvider).delete(id);
    ref.invalidateSelf();
    return result;
  }
}
