import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/application/open_sessions.dart';
import 'package:shelly/features/terminal/domain/session_keeper.dart';

class RecordingKeeper implements SessionKeeper {
  final updates = <List<String>>[];
  void Function()? disconnectAll;

  @override
  void onDisconnectAll(void Function() handler) => disconnectAll = handler;

  @override
  Future<void> update(List<String> titles) async => updates.add(titles);

  @override
  Future<void> alert(String title, String body) async {}
}

void main() {
  test('tracks sessions per host and tells the keeper what is open', () {
    final keeper = RecordingKeeper();
    final container = ProviderContainer(overrides: [sessionKeeperProvider.overrideWithValue(keeper)]);
    addTearDown(container.dispose);
    final sessions = container.read(openSessionsProvider.notifier);

    final first = sessions.open('web');
    final second = sessions.open('web');
    sessions.rename(second, 'web');

    expect(sessions.latestFor('web'), second);
    expect(sessions.latestFor('db'), isNull);

    sessions
      ..close(second)
      ..close(first);
    expect(container.read(openSessionsProvider), isEmpty);
    expect(keeper.updates.last, isEmpty);
    expect(keeper.updates[2], ['', 'web']);
  });

  test('renaming keeps the queued command until it is taken', () {
    final container = ProviderContainer(overrides: [sessionKeeperProvider.overrideWithValue(RecordingKeeper())]);
    addTearDown(container.dispose);
    final sessions = container.read(openSessionsProvider.notifier);
    final id = sessions.open('web', command: 'echo hi');

    sessions.rename(id, 'web');

    expect(sessions.takeCommand(id), 'echo hi');
    expect(sessions.takeCommand(id), isNull);
  });

  test('keeps the status of each session', () {
    final container = ProviderContainer(overrides: [sessionKeeperProvider.overrideWithValue(RecordingKeeper())]);
    addTearDown(container.dispose);
    final sessions = container.read(openSessionsProvider.notifier);

    final id = sessions.open('web');
    expect(sessions.byId(id)!.status, SessionStatus.connecting);

    sessions.setStatus(id, SessionStatus.connected);
    expect(sessions.byId(id)!.status, SessionStatus.connected);
  });

  test('the notification button closes every session', () {
    final keeper = RecordingKeeper();
    final container = ProviderContainer(overrides: [sessionKeeperProvider.overrideWithValue(keeper)]);
    addTearDown(container.dispose);
    container.read(openSessionsProvider.notifier)
      ..open('web')
      ..open('db');

    keeper.disconnectAll!();

    expect(container.read(openSessionsProvider), isEmpty);
    expect(keeper.updates.last, isEmpty);
  });

  test('a session can move to another host', () {
    final container = ProviderContainer(overrides: [sessionKeeperProvider.overrideWithValue(RecordingKeeper())]);
    addTearDown(container.dispose);
    final sessions = container.read(openSessionsProvider.notifier);
    final id = sessions.open('quick:juan\nnas.lan\n22');

    sessions.reassign(id, 'saved');

    expect(sessions.latestFor('saved'), id);
    expect(sessions.latestFor('quick:juan\nnas.lan\n22'), isNull);
  });
}
