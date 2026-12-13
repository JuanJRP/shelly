import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/hosts/presentation/view_models/hosts_view_model.dart';
import 'package:shelly/features/keys/domain/entities/identity.dart';
import 'package:shelly/features/keys/presentation/view_models/keys_view_model.dart';

import '../../support/test_dependencies.dart';

void main() {
  test('the host list sees an identity as soon as it is saved or changed', () async {
    final container = ProviderContainer(overrides: testDependencies());
    addTearDown(container.dispose);
    container.listen(identityUsernamesProvider, (_, _) {});
    expect(await container.read(identityUsernamesProvider.future), isEmpty);

    final keys = container.read(keysViewModelProvider.notifier);
    final saved = await keys.saveIdentity((name: 'Trabajo', username: 'juan', keyId: null, password: 'x'));
    final identity = (saved as Ok<Identity>).value;
    expect(await container.read(identityUsernamesProvider.future), {identity.id: 'juan'});

    await keys.saveIdentity((name: 'Trabajo', username: 'jrp', keyId: null, password: 'x'), existing: identity);
    expect(await container.read(identityUsernamesProvider.future), {identity.id: 'jrp'});
  });
}
