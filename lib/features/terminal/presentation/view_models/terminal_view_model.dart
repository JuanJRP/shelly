import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:xterm/xterm.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../connection/application/connection_providers.dart';
import '../../../connection/application/use_cases/connect_to_host.dart';
import '../../../connection/domain/services/ssh_connector.dart';
import '../../../hosts/application/hosts_providers.dart';

sealed class TerminalStatus {
  const TerminalStatus();
}

final class Connecting extends TerminalStatus {
  const Connecting();
}

final class Connected extends TerminalStatus {
  const Connected();
}

final class Disconnected extends TerminalStatus {
  const Disconnected([this.error]);

  final String? error;
}

final class ConnectionCancelled extends TerminalStatus {
  const ConnectionCancelled();
}

typedef TerminalState = ({String title, TerminalStatus status});

abstract interface class ConnectionPrompts {
  Future<String?> askUsername(String hostAlias);

  Future<String?> askPassword(String target);

  Future<bool> confirmHostKey(String hostAlias, HostKeyPrompt prompt);
}

final terminalViewModelProvider = NotifierProvider.autoDispose.family<TerminalViewModel, TerminalState, String>(
  TerminalViewModel.new,
);

class TerminalViewModel extends Notifier<TerminalState> {
  TerminalViewModel(this.hostId);

  final String hostId;
  final terminal = Terminal(maxLines: 10000);
  ShellSession? _session;
  StreamSubscription<String>? _output;

  @override
  TerminalState build() {
    ref.onDispose(_closeSession);
    return (title: '', status: const Connecting());
  }

  Future<void> connect(ConnectionPrompts prompts) async {
    _closeSession();
    state = (title: state.title, status: const Connecting());

    final host = switch (await ref.read(loadHostFormProvider)(hostId)) {
      Ok(value: (host: final host?, groups: _)) => host,
      Ok() => null,
      Err() => null,
    };
    if (!ref.mounted) return;
    if (host == null) {
      state = (title: state.title, status: const Disconnected('El host ya no existe'));
      return;
    }
    state = (title: host.alias, status: const Connecting());

    final username = host.username ?? await prompts.askUsername(host.alias);
    if (!ref.mounted) return;
    if (username == null || username.trim().isEmpty) {
      state = (title: host.alias, status: const ConnectionCancelled());
      return;
    }

    final result = await ref.read(connectToHostProvider)(
      host,
      username: username.trim(),
      columns: terminal.viewWidth,
      rows: terminal.viewHeight,
      confirmHostKey: (prompt) => prompts.confirmHostKey(host.alias, prompt),
      askPassword: () => prompts.askPassword('$username@${host.address.value}'),
    );
    if (!ref.mounted) {
      if (result case Ok(value: final session)) session.close();
      return;
    }

    switch (result) {
      case Ok(value: final session):
        _attach(session);
        state = (title: host.alias, status: const Connected());
      case Err(failure: CancelledFailure()):
        state = (title: host.alias, status: const ConnectionCancelled());
      case Err(:final failure):
        state = (title: host.alias, status: Disconnected(failure.message));
    }
  }

  void disconnect() {
    _closeSession();
    state = (title: state.title, status: const Disconnected());
  }

  void _attach(ShellSession session) {
    _session = session;
    _output = session.output.transform(const Utf8Decoder(allowMalformed: true)).listen(terminal.write);
    terminal.onOutput = (data) => session.write(utf8.encode(data));
    terminal.onResize = (columns, rows, _, _) => session.resize(columns, rows);
    session.done.whenComplete(() {
      if (ref.mounted && identical(_session, session)) {
        _closeSession();
        state = (title: state.title, status: const Disconnected());
      }
    });
  }

  void _closeSession() {
    terminal.onOutput = null;
    terminal.onResize = null;
    unawaited(_output?.cancel());
    _output = null;
    _session?.close();
    _session = null;
  }
}
