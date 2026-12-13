import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../application/hosts_providers.dart';
import '../../application/use_cases/load_host_form.dart';
import '../../application/use_cases/save_host.dart';
import '../../domain/entities/group.dart';
import '../../domain/entities/host.dart';
import 'hosts_view_model.dart';

final hostEditViewModelProvider = AsyncNotifierProvider.autoDispose.family<HostEditViewModel, HostForm, String?>(
  HostEditViewModel.new,
);

class HostEditViewModel extends AsyncNotifier<HostForm> {
  HostEditViewModel(this.hostId);

  final String? hostId;

  @override
  Future<HostForm> build() async => switch (await ref.watch(loadHostFormProvider)(hostId)) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };

  Future<Result<Host>> save(HostDraft draft) async {
    final result = await ref.read(saveHostProvider)(draft, existing: state.value?.host);
    if (result is Ok) ref.invalidate(hostsViewModelProvider);
    return result;
  }

  Future<Result<Group>> createGroup(String name) async {
    final result = await ref.read(createGroupProvider)(name);
    if (result case Ok(value: final group)) {
      final form = state.requireValue;
      state = AsyncData((
        host: form.host,
        groups: [...form.groups, group],
        identities: form.identities,
        jumpHosts: form.jumpHosts,
      ));
    }
    return result;
  }
}
