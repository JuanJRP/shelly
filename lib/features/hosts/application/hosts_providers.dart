import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../keys/application/keys_providers.dart';
import '../domain/cloud_inventory.dart';
import '../domain/lan_discovery.dart';
import '../domain/repositories/group_repository.dart';
import '../domain/repositories/host_repository.dart';
import '../domain/services/text_file_picker.dart';
import 'use_cases/organize_hosts.dart';
import 'use_cases/create_group.dart';
import 'use_cases/delete_host.dart';
import 'use_cases/load_host_form.dart';
import 'use_cases/load_host_list.dart';
import 'use_cases/save_host.dart';

// Implementations are bound in app/dependencies.dart; application code must not import infrastructure.
final hostRepositoryProvider = Provider<HostRepository>(
  (_) => throw UnimplementedError('hostRepositoryProvider must be overridden'),
);
final groupRepositoryProvider = Provider<GroupRepository>(
  (_) => throw UnimplementedError('groupRepositoryProvider must be overridden'),
);

final loadHostListProvider = Provider(
  (ref) => LoadHostList(ref.watch(hostRepositoryProvider), ref.watch(groupRepositoryProvider)),
);
final saveHostProvider = Provider((ref) => SaveHost(ref.watch(hostRepositoryProvider)));
final deleteHostProvider = Provider((ref) => DeleteHost(ref.watch(hostRepositoryProvider)));
final textFilePickerProvider = Provider<TextFilePicker>(
  (_) => throw UnimplementedError('textFilePickerProvider must be overridden'),
);
final saveGroupProvider = Provider((ref) => SaveGroup(ref.watch(groupRepositoryProvider)));
final importHostsProvider = Provider((ref) => ImportHosts(ref.watch(hostRepositoryProvider)));
final cloudInventoryProvider = Provider<CloudInventory>(
  (_) => throw UnimplementedError('cloudInventoryProvider must be overridden'),
);
final lanScannerProvider = Provider<LanScanner>(
  (_) => throw UnimplementedError('lanScannerProvider must be overridden'),
);
final importFromLanProvider = Provider(
  (ref) => ImportFromLan(ref.watch(lanScannerProvider), ref.watch(importHostsProvider)),
);
final importFromCloudProvider = Provider(
  (ref) => ImportFromCloud(ref.watch(cloudInventoryProvider), ref.watch(importHostsProvider)),
);
final createGroupProvider = Provider((ref) => CreateGroup(ref.watch(groupRepositoryProvider)));
final loadHostFormProvider = Provider(
  (ref) => LoadHostForm(
    ref.watch(hostRepositoryProvider),
    ref.watch(groupRepositoryProvider),
    ref.watch(identityRepositoryProvider),
  ),
);
