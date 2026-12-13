import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../../vault/application/vault_providers.dart';
import '../../application/keys_providers.dart';
import '../../application/use_cases/key_use_cases.dart';
import '../../domain/entities/identity.dart';
import '../../domain/entities/ssh_key.dart';

final keysViewModelProvider = AsyncNotifierProvider<KeysViewModel, KeysOverview>(KeysViewModel.new);

class KeysViewModel extends AsyncNotifier<KeysOverview> {
  @override
  Future<KeysOverview> build() async {
    ref.watch(vaultRevisionProvider);
    return switch (await ref.watch(loadKeysProvider)()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<Result<SshKey>> generate(String name, KeyType type) =>
      _refreshAfter(ref.read(generateKeyProvider)(name, type));

  Future<Result<SshKey>> import(String name, String pem, String passphrase) =>
      _refreshAfter(ref.read(importKeyProvider)(name, pem, passphrase: passphrase));

  Future<Result<void>> setInAgent(SshKey key, bool inAgent) =>
      _refreshAfter(ref.read(sshKeyRepositoryProvider).save(key.copyWith(inAgent: inAgent)));

  Future<Result<SshKey>> setCertificate(SshKey key, String text) =>
      _refreshAfter(ref.read(setCertificateProvider)(key, text));

  Future<Result<void>> deleteKey(String id) => _refreshAfter(ref.read(deleteKeyProvider)(id));

  Future<Result<Identity>> saveIdentity(IdentityDraft draft, {Identity? existing}) =>
      _refreshAfter(ref.read(saveIdentityProvider)(draft, existing: existing));

  Future<Result<void>> deleteIdentity(String id) => _refreshAfter(ref.read(deleteIdentityProvider)(id));

  Future<Result<T>> _refreshAfter<T>(Future<Result<T>> action) async {
    final result = await action;
    // Other screens show keys and identities too, like the username on each host row.
    if (result is Ok) ref.read(vaultRevisionProvider.notifier).bump();
    return result;
  }
}
