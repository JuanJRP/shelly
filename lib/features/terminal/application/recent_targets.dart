import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/command_history.dart';
import 'terminal_settings_providers.dart';

/// What was typed in quick connect, kept in the command history store under a key no host id can take.
const _key = 'quick-connect';

final recentTargetsProvider = AsyncNotifierProvider<RecentTargets, List<String>>(RecentTargets.new);

class RecentTargets extends AsyncNotifier<List<String>> {
  static const limit = 5;

  @override
  Future<List<String>> build() => ref.read(commandHistoryStoreProvider).load(_key);

  Future<void> add(String target) async => _save(remember(await future, target, limit: limit));

  Future<void> remove(String target) async => _save([
    for (final t in await future)
      if (t != target) t,
  ]);

  Future<void> _save(List<String> targets) async {
    state = AsyncData(targets);
    await ref.read(commandHistoryStoreProvider).save(_key, targets);
  }
}
