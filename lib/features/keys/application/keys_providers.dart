import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../hosts/application/hosts_providers.dart';
import '../domain/repositories/identity_repository.dart';
import '../domain/repositories/ssh_key_repository.dart';
import '../domain/services/ssh_key_tool.dart';
import 'use_cases/key_use_cases.dart';

// Implementations are bound in app/dependencies.dart.
final sshKeyRepositoryProvider = Provider<SshKeyRepository>(
  (_) => throw UnimplementedError('sshKeyRepositoryProvider must be overridden'),
);
final identityRepositoryProvider = Provider<IdentityRepository>(
  (_) => throw UnimplementedError('identityRepositoryProvider must be overridden'),
);
final sshKeyToolProvider = Provider<SshKeyTool>(
  (_) => throw UnimplementedError('sshKeyToolProvider must be overridden'),
);

final loadKeysProvider = Provider(
  (ref) => LoadKeys(
    ref.watch(sshKeyRepositoryProvider),
    ref.watch(identityRepositoryProvider),
    ref.watch(hostRepositoryProvider),
  ),
);
final generateKeyProvider = Provider(
  (ref) => GenerateKey(ref.watch(sshKeyToolProvider), ref.watch(sshKeyRepositoryProvider)),
);
final importKeyProvider = Provider(
  (ref) => ImportKey(ref.watch(sshKeyToolProvider), ref.watch(sshKeyRepositoryProvider)),
);
final setCertificateProvider = Provider((ref) => SetCertificate(ref.watch(sshKeyRepositoryProvider)));
final deleteKeyProvider = Provider(
  (ref) => DeleteKey(ref.watch(sshKeyRepositoryProvider), ref.watch(identityRepositoryProvider)),
);
final saveIdentityProvider = Provider((ref) => SaveIdentity(ref.watch(identityRepositoryProvider)));
final deleteIdentityProvider = Provider(
  (ref) => DeleteIdentity(ref.watch(identityRepositoryProvider), ref.watch(hostRepositoryProvider)),
);
