import '../../../../core/failure.dart';
import '../../../../core/id.dart';
import '../../../../core/result.dart';
import '../../../hosts/domain/repositories/host_repository.dart';
import '../../domain/certificate.dart';
import '../../domain/entities/identity.dart';
import '../../domain/entities/ssh_key.dart';
import '../../domain/repositories/identity_repository.dart';
import '../../domain/repositories/ssh_key_repository.dart';
import '../../domain/services/ssh_key_tool.dart';
import '../../../../core/i18n.dart';

typedef KeysOverview = ({
  List<SshKey> keys,
  List<Identity> identities,
  Map<String, int> identitiesPerKey,
  Map<String, int> hostsPerIdentity,
});

int _byName(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());

class LoadKeys {
  const LoadKeys(this._keys, this._identities, this._hosts);

  final SshKeyRepository _keys;
  final IdentityRepository _identities;
  final HostRepository _hosts;

  Future<Result<KeysOverview>> call() async {
    switch ((await _keys.getAll(), await _identities.getAll(), await _hosts.getAll())) {
      case (Ok(value: final keys), Ok(value: final identities), Ok(value: final hosts)):
        final identitiesPerKey = <String, int>{};
        for (final identity in identities) {
          if (identity.keyId case final keyId?) identitiesPerKey[keyId] = (identitiesPerKey[keyId] ?? 0) + 1;
        }
        final hostsPerIdentity = <String, int>{};
        for (final host in hosts) {
          if (host.identityId case final id?) hostsPerIdentity[id] = (hostsPerIdentity[id] ?? 0) + 1;
        }
        return Ok((
          keys: [...keys]..sort((a, b) => _byName(a.name, b.name)),
          identities: [...identities]..sort((a, b) => _byName(a.name, b.name)),
          identitiesPerKey: identitiesPerKey,
          hostsPerIdentity: hostsPerIdentity,
        ));
      case (Err(:final failure), _, _) || (_, Err(:final failure), _) || (_, _, Err(:final failure)):
        return Err(failure);
    }
  }
}

class GenerateKey {
  const GenerateKey(this._tool, this._keys);

  final SshKeyTool _tool;
  final SshKeyRepository _keys;

  Future<Result<SshKey>> call(String name, KeyType type) async {
    final keyName = name.trim().isEmpty ? 'id_${type.name}' : name.trim();
    return switch (await _tool.generate(type, keyName)) {
      Ok(value: final material) => _store(_keys, keyName, material),
      Err(:final failure) => Err(failure),
    };
  }
}

class ImportKey {
  const ImportKey(this._tool, this._keys);

  final SshKeyTool _tool;
  final SshKeyRepository _keys;

  Future<Result<SshKey>> call(String name, String pem, {String? passphrase}) async {
    if (name.trim().isEmpty) {
      return Err(ValidationFailure(tr('Escribe un nombre para la clave'), field: 'name'));
    }
    return switch (_tool.read(pem.trim(), passphrase: passphrase)) {
      Ok(value: final material) => _store(_keys, name.trim(), material),
      Err(:final failure) => Err(failure),
    };
  }
}

Future<Result<SshKey>> _store(SshKeyRepository keys, String name, KeyMaterial material) async {
  final key = SshKey(
    id: newId(),
    name: name,
    type: material.type,
    publicKey: material.publicKey,
    privateKey: material.privateKey,
    fingerprint: material.fingerprint,
  );
  return switch (await keys.save(key)) {
    Ok() => Ok(key),
    Err(:final failure) => Err(failure),
  };
}

/// Attaches an OpenSSH user certificate to a key, or removes it with an empty [text].
class SetCertificate {
  const SetCertificate(this._keys);

  final SshKeyRepository _keys;

  Future<Result<SshKey>> call(SshKey key, String text) async {
    final trimmed = text.trim();
    if (trimmed.isNotEmpty && readCertificate(key.publicKey, trimmed) == null) {
      return Err(
        ValidationFailure(
          tr('No es un certificado de usuario de esta clave (el archivo *-cert.pub)'),
          field: 'certificate',
        ),
      );
    }
    final updated = key.copyWith(certificate: trimmed.isEmpty ? null : trimmed);
    return switch (await _keys.save(updated)) {
      Ok() => Ok(updated),
      Err(:final failure) => Err(failure),
    };
  }
}

class DeleteKey {
  const DeleteKey(this._keys, this._identities);

  final SshKeyRepository _keys;
  final IdentityRepository _identities;

  Future<Result<void>> call(String id) async {
    switch (await _identities.getAll()) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final identities):
        final users = identities.where((i) => i.keyId == id).map((i) => i.name).toList();
        if (users.isNotEmpty) {
          return Err(ValidationFailure(tr('La usan estas identidades: {0}', [users.join(', ')])));
        }
        return _keys.delete(id);
    }
  }
}

typedef IdentityDraft = ({String name, String username, String? keyId, String password});

class SaveIdentity {
  const SaveIdentity(this._identities);

  final IdentityRepository _identities;

  Future<Result<Identity>> call(IdentityDraft draft, {Identity? existing}) async {
    final username = draft.username.trim();
    if (username.isEmpty) {
      return Err(ValidationFailure(tr('Escribe el usuario'), field: 'username'));
    }
    final identity = Identity(
      id: existing?.id ?? newId(),
      name: draft.name.trim().isEmpty ? username : draft.name.trim(),
      username: username,
      keyId: draft.keyId,
      password: draft.password.isEmpty ? null : draft.password,
    );
    return switch (await _identities.save(identity)) {
      Ok() => Ok(identity),
      Err(:final failure) => Err(failure),
    };
  }
}

class DeleteIdentity {
  const DeleteIdentity(this._identities, this._hosts);

  final IdentityRepository _identities;
  final HostRepository _hosts;

  Future<Result<void>> call(String id) async {
    switch (await _hosts.getAll()) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final hosts):
        final users = hosts.where((h) => h.identityId == id).map((h) => h.alias).toList();
        if (users.isNotEmpty) {
          return Err(ValidationFailure(tr('La usan estos hosts: {0}', [users.join(', ')])));
        }
        return _identities.delete(id);
    }
  }
}
