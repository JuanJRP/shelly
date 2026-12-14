import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/id.dart';
import '../domain/session_keeper.dart';
import '../../../core/i18n.dart';

// Bound in app/dependencies.dart.
final sessionKeeperProvider = Provider<SessionKeeper>(
  (_) => throw UnimplementedError('sessionKeeperProvider must be overridden'),
);

enum SessionStatus {
  connecting('conectando'),
  connected('conectada'),
  reconnecting('reconectando'),
  disconnected('desconectada');

  const SessionStatus(this._label);

  final String _label;

  String get label => tr(_label);
}

/// [command] is typed once the session connects; [background] sessions connect without being shown.
typedef OpenSession = ({
  String id,
  String hostId,
  String title,
  String? command,
  bool background,
  SessionStatus status,
});

final openSessionsProvider = NotifierProvider<OpenSessions, List<OpenSession>>(OpenSessions.new);

class OpenSessions extends Notifier<List<OpenSession>> {
  @override
  List<OpenSession> build() {
    ref.read(sessionKeeperProvider).onDisconnectAll(closeAll);
    return const [];
  }

  String open(String hostId, {String? command, bool background = false}) {
    final id = newId();
    _set([
      ...state,
      (id: id, hostId: hostId, title: '', command: command, background: background, status: SessionStatus.connecting),
    ]);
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

  void rename(String id, String title) => _set([for (final s in state) s.id == id ? _with(s, title: title, command: s.command) : s]);

  /// Points the session at another host, as when a quick connection is saved as a host.
  void reassign(String id, String hostId) => _set([
    for (final s in state)
      if (s.id == id)
        (id: s.id, hostId: hostId, title: s.title, command: s.command, background: s.background, status: s.status)
      else
        s,
  ]);

  void setStatus(String id, SessionStatus status) {
    if (byId(id)?.status case final current? when current != status) {
      state = [for (final s in state) s.id == id ? _with(s, command: s.command, status: status) : s];
    }
  }

  OpenSession _with(OpenSession s, {String? title, String? command, SessionStatus? status}) => (
    id: s.id,
    hostId: s.hostId,
    title: title ?? s.title,
    command: command,
    background: s.background,
    status: status ?? s.status,
  );

  /// The session's terminal hangs up when its id leaves the list.
  void close(String id) => _set([
    for (final s in state)
      if (s.id != id) s,
  ]);

  void closeAll() => _set(const []);

  void _set(List<OpenSession> sessions) {
    state = sessions;
    unawaited(ref.read(sessionKeeperProvider).update([for (final s in sessions) s.title]));
  }
}
