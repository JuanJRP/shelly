import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../../hosts/application/hosts_providers.dart';
import '../../../hosts/application/use_cases/load_host_list.dart';
import '../../../vault/application/vault_providers.dart';

final filesViewModelProvider = FutureProvider<List<HostSection>>((ref) async {
  ref.watch(vaultRevisionProvider);
  return switch (await ref.watch(loadHostListProvider)()) {
    Ok(:final value) => [
      for (final section in value)
        if (section.hosts.isNotEmpty) section,
    ],
    Err(:final failure) => throw failure,
  };
});
