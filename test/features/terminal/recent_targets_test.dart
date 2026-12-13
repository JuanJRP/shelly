import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/application/recent_targets.dart';

import '../../support/test_dependencies.dart';

void main() {
  test('remembers the last quick connections, newest first, and forgets one on request', () async {
    final container = ProviderContainer(overrides: testDependencies());
    addTearDown(container.dispose);
    container.listen(recentTargetsProvider, (_, _) {});
    final recent = container.read(recentTargetsProvider.notifier);
    expect(await container.read(recentTargetsProvider.future), isEmpty);

    for (var i = 1; i <= 7; i++) {
      await recent.add('juan@server$i');
    }
    await recent.add('juan@server3');
    expect(container.read(recentTargetsProvider).value, [
      'juan@server3',
      'juan@server7',
      'juan@server6',
      'juan@server5',
      'juan@server4',
    ]);

    await recent.remove('juan@server7');
    expect(container.read(recentTargetsProvider).value, hasLength(4));
    expect(container.read(recentTargetsProvider).value, isNot(contains('juan@server7')));
  });
}
