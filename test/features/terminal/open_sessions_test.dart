import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/application/open_sessions.dart';
import 'package:shelly/features/terminal/domain/session_keeper.dart';

class RecordingKeeper implements SessionKeeper {
  final updates = <List<String>>[];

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
}
