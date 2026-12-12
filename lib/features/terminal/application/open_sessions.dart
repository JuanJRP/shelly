import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/id.dart';
import '../domain/session_keeper.dart';

// Bound in app/dependencies.dart.
final sessionKeeperProvider = Provider<SessionKeeper>(
  (_) => throw UnimplementedError('sessionKeeperProvider must be overridden'),
);

typedef OpenSession = ({String id, String hostId, String title});

final openSessionsProvider = NotifierProvider<OpenSessions, List<OpenSession>>(OpenSessions.new);

class OpenSessions extends Notifier<List<OpenSession>> {
  @override
  List<OpenSession> build() => const [];

  String open(String hostId, {String title = ''}) {
    final id = newId();
    _set([...state, (id: id, hostId: hostId, title: title)]);
    return id;
  }

  /// The most recent session for [hostId], so tapping a host goes back to it instead of opening another.
  String? latestFor(String hostId) => state.where((s) => s.hostId == hostId).lastOrNull?.id;

  OpenSession? byId(String id) => state.where((s) => s.id == id).firstOrNull;

  void rename(String id, String title) =>
      _set([for (final s in state) s.id == id ? (id: s.id, hostId: s.hostId, title: title) : s]);

  void close(String id) => _set([
    for (final s in state)
      if (s.id != id) s,
  ]);

  void _set(List<OpenSession> sessions) {
    state = sessions;
    unawaited(ref.read(sessionKeeperProvider).update([for (final s in sessions) s.title]));
  }
}
