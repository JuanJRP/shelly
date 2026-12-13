import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../application/terminal_settings_providers.dart';
import '../../domain/session_log.dart';

final sessionLogsViewModelProvider = AsyncNotifierProvider.autoDispose<SessionLogsViewModel, List<SessionLogInfo>>(
  SessionLogsViewModel.new,
);

class SessionLogsViewModel extends AsyncNotifier<List<SessionLogInfo>> {
  @override
  Future<List<SessionLogInfo>> build() async => switch (await ref.watch(sessionLogStoreProvider).list()) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };

  Future<Result<String>> text(String id) async => switch (await ref.read(sessionLogStoreProvider).read(id)) {
    Ok(:final value) => Ok(plainText(value)),
    Err(:final failure) => Err(failure),
  };

  Future<void> delete(String id) async {
    await ref.read(sessionLogStoreProvider).delete(id);
    ref.invalidateSelf();
  }
}
