import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:xterm/xterm.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../connection/application/connection_providers.dart';
import '../../../connection/application/use_cases/connect_to_host.dart';
import '../../../connection/application/use_cases/port_forwards.dart';
import '../../../connection/domain/services/ssh_connector.dart';
import '../../../hosts/application/hosts_providers.dart';
import '../../../hosts/domain/entities/host.dart';
import '../../../hosts/domain/value_objects/hostname.dart';
import '../../../hosts/domain/value_objects/port.dart';
import '../../../snippets/application/snippets_providers.dart';
import '../../../snippets/domain/snippet_template.dart';
import '../../application/open_sessions.dart';
import '../../application/terminal_settings_providers.dart';
import '../../domain/alerts.dart';
import '../../domain/command_history.dart';
import '../../domain/local_shell.dart';
import '../../domain/serial.dart';
import '../../domain/modifiers.dart';
import '../../domain/quick_connect.dart';
import '../../domain/search.dart';
import '../../domain/session_log.dart';
import '../../domain/terminal_settings.dart';
import '../../domain/working_directory.dart';
import '../../../../core/i18n.dart';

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

final class Reconnecting extends TerminalStatus {
  const Reconnecting(this.attempt);

  final int attempt;
}

final class ConnectionCancelled extends TerminalStatus {
  const ConnectionCancelled();
}

/// [theme] and [font] are the host's own, when it sets them.
typedef TerminalState = ({
  String title,

  /// How and where it connects, like `SSH · juan@nas.lan`.
  String detail,
  TerminalStatus status,
  bool ctrl,
  bool alt,
  TerminalThemeId? theme,
  TerminalFont? font,
});

extension on TerminalState {
  TerminalState copyWith({
    String? title,
    String? detail,
    TerminalStatus? status,
    bool? ctrl,
    bool? alt,
    TerminalThemeId? theme,
    TerminalFont? font,
  }) => (
    title: title ?? this.title,
    detail: detail ?? this.detail,
    status: status ?? this.status,
    ctrl: ctrl ?? this.ctrl,
    alt: alt ?? this.alt,
    theme: theme ?? this.theme,
    font: font ?? this.font,
  );
}

abstract interface class ConnectionPrompts {
  Future<String?> askUsername(String hostAlias);

  Future<String?> askPassword(String target);

  Future<bool> confirmHostKey(String hostAlias, HostKeyPrompt prompt);
}

class NoPrompts implements ConnectionPrompts {
  const NoPrompts();

  @override
  Future<String?> askUsername(String hostAlias) async => null;

  @override
  Future<String?> askPassword(String target) async => null;

  @override
  Future<bool> confirmHostKey(String hostAlias, HostKeyPrompt prompt) async => false;
}

/// Keyed by session id and kept alive while the session is open, so leaving the screen does not drop the
/// connection. Closed with [TerminalViewModel.close].
final terminalViewModelProvider = NotifierProvider.family<TerminalViewModel, TerminalState, String>(
  TerminalViewModel.new,
);

class TerminalViewModel extends Notifier<TerminalState> {
  TerminalViewModel(this.sessionId);

  static const _reconnectDelays = [Duration(seconds: 2), Duration(seconds: 5), Duration(seconds: 15)];

  final String sessionId;
  final terminal = Terminal(maxLines: 10000);
  final controller = TerminalController();
  ShellSession? _session;
  StreamSubscription<String>? _output;
  bool _started = false;
  bool _latin1 = false;
  Future<SessionLogWriter?>? _log;
  final _commandLine = CommandLine();
  List<String> _history = const [];
  List<String> _snippetCommands = const [];

  /// Commands that complete what is being typed, shown above the key bar.
  final suggestions = ValueNotifier<List<String>>(const []);

  /// The shell's current folder, when it reports it.
  String? workingDirectory;

  /// Last measured round trip to the server; null until measured or where it cannot be.
  final latency = ValueNotifier<Duration?>(null);
  Timer? _pinger;
  static const pingInterval = Duration(seconds: 10);
  int _reconnectAttempt = 0;
  Timer? _reconnect;
  bool _disposed = false;

  /// The screen showing this session, while there is one; prompts with no screen are answered "no".
  ConnectionPrompts prompts = const NoPrompts();

  String? get hostId => ref.read(openSessionsProvider.notifier).byId(sessionId)?.hostId;

  @override
  TerminalState build() {
    terminal.onBell = () => _alert(null, tr('Campana'));
    terminal.onPrivateOSC = (code, args) {
      if (notificationRequest(code, args) case final request?) _alert(request.title, request.body);
      if (directoryFromOsc7(code, args) case final directory?) workingDirectory = directory;
    };
    ref.listen(openSessionsProvider, (_, sessions) {
      if (sessions.any((s) => s.id == sessionId)) return;
      _reconnect?.cancel();
      _closeSession();
      ref.invalidateSelf();
    });
    ref.onDispose(() {
      _reconnect?.cancel();
      _closeSession();
      unawaited(_log?.then((log) => log?.close()));
      // Closing the session while its screen is up rebuilds this same notifier, so this runs twice.
      if (_disposed) return;
      _disposed = true;
      suggestions.dispose();
      latency.dispose();
      controller.dispose();
    });
    return (title: '', detail: '', status: const Connecting(), ctrl: false, alt: false, theme: null, font: null);
  }

  /// Connects the first time the session is shown; later visits find it already running.
  void start() {
    if (_started) return;
    _started = true;
    unawaited(connect());
  }

  Future<void> connect() async {
    _reconnect?.cancel();
    _closeSession();
    state = state.copyWith(status: const Connecting());
    final hostId = this.hostId;
    if (hostId == localShellHostId) {
      return _startLocal(
        tr('Este dispositivo'),
        () => ref.read(localShellProvider).start(columns: terminal.viewWidth, rows: terminal.viewHeight),
      );
    }
    if (parseSerialHostId(hostId ?? '') case (:final deviceId, :final baud)) {
      return _startLocal(tr('Serial · {0}', [baud]), () => ref.read(serialPortsProvider).open(deviceId, baud));
    }

    final quick = parseQuickHostId(hostId ?? '');
    final host = quick != null
        ? switch ((Hostname.create(quick.address), Port.create(quick.port))) {
            (Ok(value: final address), Ok(value: final port)) => Host(
              id: hostId!,
              alias: quickLabel(quick),
              address: address,
              port: port,
              username: quick.username,
            ),
            _ => null,
          }
        : switch (await ref.read(loadHostFormProvider)(hostId)) {
            Ok(value: (host: final host?, :final groups, identities: _, jumpHosts: _)) => withGroupDefaults(
              host,
              groups.where((g) => g.id == host.groupId).firstOrNull,
            ),
            Ok() => null,
            Err() => null,
          };
    if (!ref.mounted) return;
    if (hostId == null || host == null) {
      state = state.copyWith(status: Disconnected(tr('El host ya no existe')));
      return;
    }
    _latin1 = host.encoding == 'latin1';
    state = state.copyWith(
      title: host.alias,
      detail: '${hostSummary(host)} · ${hostTarget(host)}',
      status: const Connecting(),
      theme: _sessionAppearance ? null : TerminalThemeId.values.asNameMap()[host.terminalTheme],
      font: _sessionAppearance ? null : TerminalFont.values.asNameMap()[host.terminalFont],
    );
    ref.read(openSessionsProvider.notifier).rename(sessionId, host.alias);

    final result = await ref.read(connectToHostProvider)(
      host,
      columns: terminal.viewWidth,
      rows: terminal.viewHeight,
      askUsername: (alias) => prompts.askUsername(alias),
      confirmHostKey: (alias, prompt) => prompts.confirmHostKey(alias, prompt),
      askPassword: (target) => prompts.askPassword(target),
    );
    if (!ref.mounted) {
      if (result case Ok(value: final session)) session.close();
      return;
    }

    switch (result) {
      case Ok(value: final session):
        if (ref.read(terminalSettingsProvider).logSessions) {
          _log ??= ref
              .read(sessionLogStoreProvider)
              .start(host.alias)
              .then<SessionLogWriter?>((log) => log, onError: (_) => null);
        }
        _attach(session);
        unawaited(_loadSuggestionSources(hostId));
        _reconnectAttempt = 0;
        state = state.copyWith(title: host.alias, status: const Connected());
        for (final (rule, started) in await ref.read(startPortForwardsProvider)(hostId, session)) {
          if (!ref.mounted || !identical(_session, session)) return;
          terminal.write(switch (started) {
            Ok() => '\x1b[2m[port forwarding] ${describeForward(rule)}\x1b[0m\r\n',
            Err(:final failure) => '\x1b[33m[port forwarding] ${describeForward(rule)}: ${failure.message}\x1b[0m\r\n',
          });
        }
        final commands = [
          ...await ref.read(loadOnConnectCommandsProvider)(startupCommand: host.startupCommand),
          ?ref.read(openSessionsProvider.notifier).takeCommand(sessionId),
        ];
        if (ref.mounted && identical(_session, session)) {
          for (final command in commands) {
            session.write(_encode('$command\r'));
          }
        }
      case Err(failure: CancelledFailure()):
        state = state.copyWith(title: host.alias, status: const ConnectionCancelled());
      case Err(:final failure) when _reconnectAttempt > 0:
        _scheduleReconnect(failure.message);
      case Err(:final failure):
        state = state.copyWith(title: host.alias, status: Disconnected(failure.message));
    }
  }

  /// Sessions on this device itself, with no host to log in to: the local shell and serial lines.
  Future<void> _startLocal(String title, Future<Result<ShellSession>> Function() open) async {
    _latin1 = false;
    state = state.copyWith(title: title, detail: tr('Local'), status: const Connecting());
    ref.read(openSessionsProvider.notifier).rename(sessionId, title);
    final result = await open();
    if (!ref.mounted) {
      if (result case Ok(value: final session)) session.close();
      return;
    }
    switch (result) {
      case Ok(value: final session):
        _attach(session);
        state = state.copyWith(status: const Connected());
        if (ref.read(openSessionsProvider.notifier).takeCommand(sessionId) case final command?) {
          session.write(_encode('$command\r'));
        }
      case Err(:final failure):
        state = state.copyWith(status: Disconnected(failure.message));
    }
  }

  /// A dropped connection (network change, server restart) is retried a few times before giving up.
  void _scheduleReconnect(String reason) {
    if (_reconnectAttempt >= _reconnectDelays.length) {
      _reconnectAttempt = 0;
      state = state.copyWith(status: Disconnected(reason));
      return;
    }
    state = state.copyWith(status: Reconnecting(_reconnectAttempt + 1));
    _reconnect = Timer(_reconnectDelays[_reconnectAttempt++], () => unawaited(connect()));
  }

  void close() => ref.read(openSessionsProvider.notifier).close(sessionId);

  @override
  set state(TerminalState value) {
    super.state = value;
    ref.read(openSessionsProvider.notifier).setStatus(sessionId, switch (value.status) {
      Connected() => SessionStatus.connected,
      Connecting() => SessionStatus.connecting,
      Reconnecting() => SessionStatus.reconnecting,
      Disconnected() || ConnectionCancelled() => SessionStatus.disconnected,
    });
  }

  static const _alertGap = Duration(seconds: 5);
  DateTime? _lastAlert;

  /// A short vibration when this session is on screen; otherwise a notification, at most one every few seconds.
  void _alert(String? title, String body) {
    final visible = prompts is! NoPrompts && WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (visible) {
      unawaited(HapticFeedback.vibrate());
      return;
    }
    final now = DateTime.now();
    if (_lastAlert != null && now.difference(_lastAlert!) < _alertGap) return;
    _lastAlert = now;
    unawaited(ref.read(sessionKeeperProvider).alert(title == null ? state.title : '${state.title}: $title', body));
  }

  Future<void> _loadSuggestionSources(String hostId) async {
    final history = await ref.read(commandHistoryStoreProvider).load(hostId);
    final snippets = switch (await ref.read(snippetRepositoryProvider).getAll()) {
      Ok(:final value) => [
        for (final snippet in value)
          if (snippetVariables(snippet.command).isEmpty) snippet.command,
      ],
      Err() => const <String>[],
    };
    if (!ref.mounted) return;
    _history = history;
    _snippetCommands = snippets;
  }

  /// Remembers finished commands that were echoed back, so passwords typed at a prompt never are.
  void _track(String typed) {
    final currentLine = terminal.buffer.currentLine.getText();
    final finished = _commandLine.input(typed);
    final hostId = this.hostId;
    if (finished != null && finished.trim().isNotEmpty && hostId != null) {
      final tail = finished.length > 20 ? finished.substring(finished.length - 20) : finished;
      if (currentLine.contains(tail)) {
        _history = remember(_history, finished);
        unawaited(ref.read(commandHistoryStoreProvider).save(hostId, _history));
      }
    }
    suggestions.value = ref.read(terminalSettingsProvider).suggestCommands
        ? suggestCommands(_commandLine.text ?? '', _history, _snippetCommands)
        : const [];
  }

  /// Types the rest of [command] after what is already on the line.
  void complete(String command) {
    final typed = _commandLine.text;
    if (typed != null && command.startsWith(typed)) terminal.textInput(command.substring(typed.length));
  }

  /// Commands this host has seen, newest first.
  List<String> get history => _history;

  bool _sessionAppearance = false;

  /// Changes the look of this session only; reconnecting keeps it.
  void setAppearance({TerminalThemeId? theme, TerminalFont? font}) {
    _sessionAppearance = true;
    state = state.copyWith(theme: theme, font: font);
  }

  /// Saves this session's look as the host's own, so every session to it opens that way.
  Future<Result<void>> saveAppearanceForHost() async {
    final hostId = this.hostId;
    final List<Host> hosts;
    switch (await ref.read(hostRepositoryProvider).getAll()) {
      case Ok(:final value):
        hosts = value;
      case Err(:final failure):
        return Err(failure);
    }
    final host = hosts.where((h) => h.id == hostId).firstOrNull;
    if (host == null) return Err(ValidationFailure(tr('Este destino no es un host guardado')));
    return ref
        .read(hostRepositoryProvider)
        .save(host.copyWith(terminalTheme: state.theme?.name, terminalFont: state.font?.name));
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

  final _highlights = <TerminalHighlight>[];

  /// Highlights every match of [query] in the scrollback; [current] stands out.
  List<TextMatch> search(String query) {
    final buffer = terminal.buffer;
    return findMatches([for (var row = 0; row < buffer.height; row++) buffer.lines[row].getText()], query);
  }

  void highlight(List<TextMatch> matches, int current) {
    clearHighlights();
    for (final (index, match) in matches.indexed) {
      _highlights.add(
        controller.highlight(
          p1: terminal.buffer.createAnchor(match.column, match.row),
          p2: terminal.buffer.createAnchor(match.column + match.length, match.row),
          color: index == current ? const Color(0xCCF0A43A) : const Color(0x55F0A43A),
        ),
      );
    }
  }

  void clearHighlights() {
    for (final highlight in _highlights) {
      highlight.dispose();
    }
    _highlights.clear();
  }

  /// Types [command] and Enter, as if the user had.
  void run(String command) => _session?.write(_encode('$command\r'));

  /// Characters ISO-8859-1 cannot hold go out as `?`, as a Latin-1 terminal would send them.
  List<int> _encode(String text) => _latin1 ? [for (final c in text.runes) c < 256 ? c : 0x3f] : utf8.encode(text);

  void paste(String text) => terminal.paste(text);

  String? takeSelection() {
    final selection = controller.selection;
    if (selection == null) return null;
    controller.clearSelection();
    return terminal.buffer.getText(selection);
  }

  void _attach(ShellSession session) {
    _session = session;
    Future<void> measure() async {
      final took = await session.ping();
      if (ref.mounted && identical(_session, session)) latency.value = took;
    }

    unawaited(measure());
    _pinger = Timer.periodic(pingInterval, (_) => measure());
    final Converter<List<int>, String> decoder = _latin1
        ? const Latin1Decoder()
        : const Utf8Decoder(allowMalformed: true);
    final log = _log;
    final output = log == null
        ? session.output
        : session.output.asyncMap((bytes) async {
            (await log)?.add(bytes);
            return bytes;
          });
    _output = output.transform(decoder).listen(terminal.write);
    terminal.onOutput = (data) {
      final current = state;
      final typed = applyModifiers(data, ctrl: current.ctrl, alt: current.alt);
      session.write(_encode(typed));
      _track(typed);
      if (current.ctrl || current.alt) state = current.copyWith(ctrl: false, alt: false);
    };
    terminal.onResize = (columns, rows, _, _) => session.resize(columns, rows);
    session.done.whenComplete(() {
      if (!ref.mounted || !identical(_session, session)) return;
      final exitedNormally = session.exitCode != null;
      _closeSession();
      if (exitedNormally) {
        state = state.copyWith(status: const Disconnected());
      } else {
        _scheduleReconnect(tr('Se perdió la conexión'));
      }
    });
  }

  void _closeSession() {
    _pinger?.cancel();
    _pinger = null;
    if (!_disposed) latency.value = null;
    terminal.onOutput = null;
    terminal.onResize = null;
    unawaited(_output?.cancel());
    _output = null;
    _session?.close();
    _session = null;
  }
}
