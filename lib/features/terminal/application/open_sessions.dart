import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/id.dart';
import '../domain/session_keeper.dart';

// Bound in app/dependencies.dart.
final sessionKeeperProvider = Provider<SessionKeeper>(
  (_) => throw UnimplementedError('sessionKeeperProvider must be overridden'),
);

/// [command] is typed once the session connects; [background] sessions connect without being shown.
typedef OpenSession = ({String id, String hostId, String title, String? command, bool background});

final openSessionsProvider = NotifierProvider<OpenSessions, List<OpenSession>>(OpenSessions.new);

class OpenSessions extends Notifier<List<OpenSession>> {
  @override
  List<OpenSession> build() => const [];

  String open(String hostId, {String? command, bool background = false}) {
    final id = newId();
    _set([...state, (id: id, hostId: hostId, title: '', command: command, background: background)]);
    return id;
  }

  /// Hands out the queued command once.
  String? takeCommand(String id) {
    final command = byId(id)?.command;
    if (command != null) _set([for (final s in state) s.id == id ? _with(s, command: null) : s]);
    return command;
  }

  /// The most recent session for [hostId], so tapping a host goes back to it instead of opening another.
  String? latestFor(String hostId) => state.where((s) => s.hostId == hostId).lastOrNull?.id;

  OpenSession? byId(String id) => state.where((s) => s.id == id).firstOrNull;

  void rename(String id, String title) => _set([for (final s in state) s.id == id ? _with(s, title: title) : s]);

  OpenSession _with(OpenSession s, {String? title, String? command}) =>
      (id: s.id, hostId: s.hostId, title: title ?? s.title, command: command, background: s.background);

  void close(String id) => _set([
    for (final s in state)
      if (s.id != id) s,
  ]);

  void _set(List<OpenSession> sessions) {
    state = sessions;
    unawaited(ref.read(sessionKeeperProvider).update([for (final s in sessions) s.title]));
  }
}
