import '../../../../core/failure.dart';
import '../../../../core/id.dart';
import '../../../../core/result.dart';
import '../../domain/entities/host.dart';
import '../../domain/repositories/host_repository.dart';
import '../../domain/value_objects/hostname.dart';
import '../../domain/value_objects/port.dart';
import '../../domain/value_objects/proxy.dart';

typedef HostDraft = ({
  String alias,
  String address,
  String port,
  String username,
  String? groupId,
  String? identityId,
  String startupCommand,
  String tags,
  String? jumpHostId,
  String proxy,
  bool agentForwarding,
  bool mosh,
});

class SaveHost {
  const SaveHost(this._hosts);

  final HostRepository _hosts;

  /// Creates a host when [existing] is null, otherwise updates it keeping the fields the form does not edit.
  Future<Result<Host>> call(HostDraft draft, {Host? existing}) async {
    final address = Hostname.create(draft.address);
    if (address is! Ok<Hostname>) {
      return const Err(ValidationFailure('Escribe una dirección válida, sin espacios', field: 'address'));
    }
    final port = switch (int.tryParse(draft.port.trim())) {
      final number? => Port.create(number),
      null => const Err<Port>(ValidationFailure('Not a number')),
    };
    if (port is! Ok<Port>) {
      return const Err(ValidationFailure('El puerto debe estar entre 1 y 65535', field: 'port'));
    }

    final proxy = draft.proxy.trim().isEmpty ? null : draft.proxy.trim();
    if (proxy != null && parseProxy(proxy) == null) {
      return const Err(ValidationFailure('Usa socks5://host:puerto o http://host:puerto', field: 'proxy'));
    }
    if (draft.mosh && (draft.jumpHostId != null || proxy != null)) {
      return const Err(ValidationFailure('Mosh va directo por UDP: sin salto ni proxy', field: 'mosh'));
    }
    if (existing != null && draft.jumpHostId == existing.id) {
      return const Err(ValidationFailure('Un host no puede saltar por sí mismo', field: 'jump'));
    }

    final alias = draft.alias.trim().isEmpty ? address.value.value : draft.alias.trim();
    final username = draft.username.trim().isEmpty ? null : draft.username.trim();
    final host = (existing ?? Host(id: newId(), alias: alias, address: address.value)).copyWith(
      alias: alias,
      address: address.value,
      port: port.value,
      username: username,
      groupId: draft.groupId,
      identityId: draft.identityId,
      startupCommand: draft.startupCommand.trim().isEmpty ? null : draft.startupCommand.trim(),
      tags: parseTags(draft.tags),
      jumpHostId: draft.jumpHostId,
      proxy: proxy,
      agentForwarding: draft.agentForwarding,
      mosh: draft.mosh,
    );

    return switch (await _hosts.save(host)) {
      Ok() => Ok(host),
      Err(:final failure) => Err(failure),
    };
  }
}

/// Comma or space separated, lower case, without repeats.
List<String> parseTags(String text) => {
  for (final tag in text.split(RegExp(r'[,\s]+')))
    if (tag.trim().isNotEmpty) tag.trim().toLowerCase(),
}.toList();
