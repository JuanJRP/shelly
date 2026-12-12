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
import '../../domain/modifiers.dart';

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

typedef TerminalState = ({String title, TerminalStatus status, bool ctrl, bool alt});

extension on TerminalState {
  TerminalState copyWith({String? title, TerminalStatus? status, bool? ctrl, bool? alt}) =>
      (title: title ?? this.title, status: status ?? this.status, ctrl: ctrl ?? this.ctrl, alt: alt ?? this.alt);
}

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
  final controller = TerminalController();
  ShellSession? _session;
  StreamSubscription<String>? _output;

  @override
  TerminalState build() {
    ref.onDispose(() {
      _closeSession();
      controller.dispose();
    });
    return (title: '', status: const Connecting(), ctrl: false, alt: false);
  }

  Future<void> connect(ConnectionPrompts prompts) async {
    _closeSession();
    state = state.copyWith(status: const Connecting());

    final host = switch (await ref.read(loadHostFormProvider)(hostId)) {
      Ok(value: (host: final host?, groups: _, identities: _)) => host,
      Ok() => null,
      Err() => null,
    };
    if (!ref.mounted) return;
    if (host == null) {
      state = state.copyWith(status: const Disconnected('El host ya no existe'));
      return;
    }
    state = state.copyWith(title: host.alias, status: const Connecting());

    final result = await ref.read(connectToHostProvider)(
      host,
      columns: terminal.viewWidth,
      rows: terminal.viewHeight,
      askUsername: () => prompts.askUsername(host.alias),
      confirmHostKey: (prompt) => prompts.confirmHostKey(host.alias, prompt),
      askPassword: prompts.askPassword,
    );
    if (!ref.mounted) {
      if (result case Ok(value: final session)) session.close();
      return;
    }

    switch (result) {
      case Ok(value: final session):
        _attach(session);
        state = state.copyWith(title: host.alias, status: const Connected());
      case Err(failure: CancelledFailure()):
        state = state.copyWith(title: host.alias, status: const ConnectionCancelled());
      case Err(:final failure):
        state = state.copyWith(title: host.alias, status: Disconnected(failure.message));
    }
  }

  void toggleCtrl() => state = state.copyWith(ctrl: !state.ctrl);

  void toggleAlt() => state = state.copyWith(alt: !state.alt);

  /// Special keys take the on-screen modifiers themselves, so Ctrl+arrow works as on a hardware keyboard.
  void sendKey(TerminalKey key) {
    final current = state;
    if (current.ctrl || current.alt) state = current.copyWith(ctrl: false, alt: false);
    terminal.keyInput(key, ctrl: current.ctrl, alt: current.alt);
  }

  void sendText(String text) => terminal.textInput(text);

  void paste(String text) => terminal.paste(text);

  String? takeSelection() {
    final selection = controller.selection;
    if (selection == null) return null;
    controller.clearSelection();
    return terminal.buffer.getText(selection);
  }

  void disconnect() {
    _closeSession();
    state = state.copyWith(status: const Disconnected());
  }

  void _attach(ShellSession session) {
    _session = session;
    _output = session.output.transform(const Utf8Decoder(allowMalformed: true)).listen(terminal.write);
    terminal.onOutput = (data) {
      final current = state;
      session.write(utf8.encode(applyModifiers(data, ctrl: current.ctrl, alt: current.alt)));
      if (current.ctrl || current.alt) state = current.copyWith(ctrl: false, alt: false);
    };
    terminal.onResize = (columns, rows, _, _) => session.resize(columns, rows);
    session.done.whenComplete(() {
      if (ref.mounted && identical(_session, session)) {
        _closeSession();
        state = state.copyWith(status: const Disconnected());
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
