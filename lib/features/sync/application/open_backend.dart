import 'dart:typed_data';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../connection/domain/entities/known_host.dart';
import '../../connection/domain/repositories/known_host_repository.dart';
import '../../keys/domain/repositories/ssh_key_repository.dart';
import '../domain/sync.dart';
import 'sync_service.dart';
import '../../../core/i18n.dart';

/// Resolves a target to a backend. Git hosts are trusted on first use and rejected if their key changes later,
/// since sync runs in the background with nobody to confirm a fingerprint.
OpenBackend backendOpener({
  required SyncFolderAccess folders,
  required GitTransport git,
  required SshKeyRepository keys,
  required KnownHostRepository knownHosts,
}) => (target) async {
  switch (target) {
    case FolderTarget():
      return Ok(_FolderBackend(folders, target));
    case GitTarget(:final keyId):
      final String privateKey;
      switch (await keys.getAll()) {
        case Err(:final failure):
          return Err(failure);
        case Ok(:final value):
          final key = value.where((k) => k.id == keyId).firstOrNull;
          if (key == null) return Err(ValidationFailure(tr('La clave del repositorio ya no existe')));
          privateKey = key.privateKey;
      }
      return Ok(
        git.open(
          target,
          privateKey: privateKey,
          verifyHostKey: (host, port, keyType, fingerprint) async {
            final known = switch (await knownHosts.find(host, port)) {
              Ok(:final value) => value,
              Err() => null,
            };
            if (known != null) return known.fingerprint == fingerprint;
            final saved = await knownHosts.save(
              KnownHost(address: host, port: port, keyType: keyType, fingerprint: fingerprint),
            );
            return saved is Ok;
          },
        ),
      );
  }
};

class _FolderBackend implements SyncBackend {
  const _FolderBackend(this._access, this._folder);

  final SyncFolderAccess _access;
  final FolderTarget _folder;

  @override
  Future<Result<Uint8List?>> read() => _access.read(_folder, syncFileName);

  @override
  Future<Result<void>> write(Uint8List bytes) => _access.write(_folder, syncFileName, bytes);
}
