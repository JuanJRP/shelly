import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/connection/domain/entities/port_forward_rule.dart';
import 'package:shelly/features/connection/domain/services/ssh_connector.dart';
import 'package:shelly/features/terminal/application/open_sessions.dart';
import 'package:shelly/features/terminal/domain/latency.dart';
import 'package:shelly/features/terminal/domain/local_shell.dart';
import 'package:shelly/features/hosts/application/hosts_providers.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';
import 'package:shelly/features/terminal/domain/terminal_settings.dart';
import 'package:shelly/features/terminal/presentation/view_models/terminal_view_model.dart';

import '../../support/test_dependencies.dart';

class RecordingShell implements ShellSession {
  RecordingShell({this.roundTrip});

  final Duration? roundTrip;
  bool closed = false;

  @override
  Stream<List<int>> get output => const Stream.empty();
  @override
  Future<void> get done => Future<void>.delayed(const Duration(days: 1));
  @override
  int? get exitCode => null;
  @override
  void write(List<int> data) {}
  @override
  void resize(int columns, int rows) {}
  @override
  Future<Result<void>> startForward(PortForwardRule rule) async => const Ok(null);
  @override
  Future<Duration?> ping() async => roundTrip;

  @override
  void close() => closed = true;
}

class FakeLocalShell implements LocalShell {
  final shell = RecordingShell(roundTrip: const Duration(milliseconds: 12));

  @override
  Future<Result<ShellSession>> start({required int columns, required int rows}) async => Ok(shell);
}

void main() {
  test('a session reports its status and hangs up when closed from the list', () async {
    final local = FakeLocalShell();
    final container = ProviderContainer(overrides: testDependencies(localShell: local));
    addTearDown(container.dispose);
    final sessions = container.read(openSessionsProvider.notifier);
    final id = sessions.open(localShellHostId);

    final viewModel = container.read(terminalViewModelProvider(id).notifier);
    await viewModel.connect();
    expect(sessions.byId(id)!.status, SessionStatus.connected);
    await Future<void>.delayed(Duration.zero);
    expect(viewModel.latency.value, const Duration(milliseconds: 12));

    sessions.close(id);
    await Future<void>.delayed(Duration.zero);

    expect(local.shell.closed, isTrue);
  });

  test('a look picked in the session can be saved on the host', () async {
    final container = ProviderContainer(overrides: testDependencies());
    addTearDown(container.dispose);
    final saved = await container.read(saveHostProvider)((
      alias: 'nas',
      address: 'nas.lan',
      port: '22',
      username: 'juan',
      groupId: null,
      identityId: null,
      startupCommand: '',
      tags: '',
      jumpHostId: null,
      proxy: '',
      agentForwarding: false,
      mosh: false,
      telnet: false,
      terminalTheme: null,
      terminalFont: null,
      encoding: null,
      environment: '',
    ));
    final host = (saved as Ok<Host>).value;
    final id = container.read(openSessionsProvider.notifier).open(host.id);
    final viewModel = container.read(terminalViewModelProvider(id).notifier);

    viewModel.setAppearance(theme: TerminalThemeId.paper);
    expect(await viewModel.saveAppearanceForHost(), isA<Ok<void>>());

    final hosts = (await container.read(hostRepositoryProvider).getAll() as Ok<List<Host>>).value;
    expect(hosts.single.terminalTheme, 'paper');
  });

  test('latency reads in milliseconds, and in seconds when slow', () {
    expect(formatLatency(const Duration(milliseconds: 12)), '12 ms');
    expect(formatLatency(const Duration(milliseconds: 1540)), '1.5 s');
  });
}
