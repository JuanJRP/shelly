import '../../../../core/failure.dart';
import '../../../../core/id.dart';
import '../../../../core/result.dart';
import '../../domain/cloud_inventory.dart';
import '../../domain/entities/group.dart';
import '../../domain/entities/host.dart';
import '../../domain/repositories/group_repository.dart';
import '../../domain/repositories/host_repository.dart';
import '../../domain/host_imports.dart';
import '../../domain/lan_discovery.dart';
import '../../domain/value_objects/hostname.dart';
import '../../domain/value_objects/port.dart';
import '../../../../core/i18n.dart';

typedef GroupDraft = ({String name, String username, String? identityId, String startupCommand});

class SaveGroup {
  const SaveGroup(this._groups);

  final GroupRepository _groups;

  Future<Result<Group>> call(Group group, GroupDraft draft) async {
    final name = draft.name.trim();
    if (name.isEmpty) return Err(ValidationFailure(tr('Ponle un nombre al grupo'), field: 'name'));
    String? optional(String text) => text.trim().isEmpty ? null : text.trim();
    final updated = group.copyWith(
      name: name,
      username: optional(draft.username),
      identityId: draft.identityId,
      startupCommand: optional(draft.startupCommand),
    );
    return switch (await _groups.save(updated)) {
      Ok() => Ok(updated),
      Err(:final failure) => Err(failure),
    };
  }
}

typedef ImportSummary = ({int added, int skipped});

/// Adds the hosts found in [text]; aliases that already exist are left alone so importing twice changes nothing.
class ImportHosts {
  const ImportHosts(this._hosts);

  final HostRepository _hosts;

  Future<Result<ImportSummary>> call(HostImportFormat format, String text) => add(format.parse(text));

  Future<Result<ImportSummary>> add(List<ImportedHost> entries) async {
    final Set<String> existing;
    switch (await _hosts.getAll()) {
      case Ok(:final value):
        existing = {for (final host in value) host.alias.toLowerCase()};
      case Err(:final failure):
        return Err(failure);
    }
    var added = 0;
    var skipped = 0;
    for (final entry in entries) {
      final address = Hostname.create(entry.address);
      final port = Port.create(entry.port);
      if (existing.contains(entry.alias.toLowerCase()) || address is! Ok<Hostname> || port is! Ok<Port>) {
        skipped++;
        continue;
      }
      final host = Host(
        id: newId(),
        alias: entry.alias,
        address: address.value,
        port: port.value,
        username: entry.username,
      );
      if (await _hosts.save(host) case Err(:final failure)) return Err(failure);
      existing.add(entry.alias.toLowerCase());
      added++;
    }
    return Ok((added: added, skipped: skipped));
  }
}

/// Lists a cloud account's machines and adds them like any other import.
class ImportFromCloud {
  const ImportFromCloud(this._inventory, this._import);

  final CloudInventory _inventory;
  final ImportHosts _import;

  Future<Result<ImportSummary>> call(CloudProvider provider, Map<String, String> credentials) async {
    for (final field in provider.fields) {
      if (!field.optional && (credentials[field.key]?.trim().isEmpty ?? true)) {
        return Err(ValidationFailure(tr('Falta {0}', [tr(field.label)]), field: field.key));
      }
    }
    return switch (await _inventory.list(provider, credentials)) {
      Ok(:final value) => _import.add(value),
      Err(:final failure) => Err(failure),
    };
  }
}

class ImportFromLan {
  const ImportFromLan(this._scanner, this._import);

  final LanScanner _scanner;
  final ImportHosts _import;

  Future<Result<ImportSummary>> call() async => switch (await _scanner.scan()) {
    Ok(:final value) => _import.add(value),
    Err(:final failure) => Err(failure),
  };
}
