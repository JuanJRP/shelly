import '../../../../core/failure.dart';
import '../../../../core/id.dart';
import '../../../../core/result.dart';
import '../../domain/entities/host.dart';
import '../../domain/repositories/host_repository.dart';
import '../../domain/value_objects/hostname.dart';
import '../../domain/value_objects/port.dart';
import '../../domain/value_objects/proxy.dart';
import '../../../../core/i18n.dart';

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
  bool telnet,
  String? terminalTheme,
  String? terminalFont,
  String? encoding,
  String environment,
});

final _environmentName = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

/// One `NAME=value` per line; null when a line is not one.
Map<String, String>? parseEnvironment(String text) {
  final environment = <String, String>{};
  for (final line in text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty)) {
    final equals = line.indexOf('=');
    if (equals <= 0 || !_environmentName.hasMatch(line.substring(0, equals))) return null;
    environment[line.substring(0, equals)] = line.substring(equals + 1);
  }
  return environment;
}

String formatEnvironment(Map<String, String> environment) =>
    [for (final MapEntry(:key, :value) in environment.entries) '$key=$value'].join('\n');

class SaveHost {
  const SaveHost(this._hosts);

  final HostRepository _hosts;

  /// Creates a host when [existing] is null, otherwise updates it keeping the fields the form does not edit.
  Future<Result<Host>> call(HostDraft draft, {Host? existing}) async {
    final address = Hostname.create(draft.address);
    if (address is! Ok<Hostname>) {
      return Err(ValidationFailure(tr('Escribe una dirección válida, sin espacios'), field: 'address'));
    }
    final port = switch (int.tryParse(draft.port.trim())) {
      final number? => Port.create(number),
      null => const Err<Port>(ValidationFailure('Not a number')),
    };
    if (port is! Ok<Port>) {
      return Err(ValidationFailure(tr('El puerto debe estar entre 1 y 65535'), field: 'port'));
    }

    final proxy = draft.proxy.trim().isEmpty ? null : draft.proxy.trim();
    if (proxy != null && parseProxy(proxy) == null) {
      return Err(ValidationFailure(tr('Usa socks5://host:puerto o http://host:puerto'), field: 'proxy'));
    }
    final environment = parseEnvironment(draft.environment);
    if (environment == null) {
      return Err(ValidationFailure(tr('Una variable por línea, como LANG=es_ES.UTF-8'), field: 'environment'));
    }
    if (draft.mosh && (draft.jumpHostId != null || proxy != null)) {
      return Err(ValidationFailure(tr('Mosh va directo por UDP: sin salto ni proxy'), field: 'mosh'));
    }
    if (draft.telnet && (draft.mosh || draft.jumpHostId != null || proxy != null)) {
      return Err(ValidationFailure(tr('Telnet va directo: sin Mosh, salto ni proxy'), field: 'telnet'));
    }
    if (existing != null && draft.jumpHostId == existing.id) {
      return Err(ValidationFailure(tr('Un host no puede saltar por sí mismo'), field: 'jump'));
    }

    // The form may have loaded before a connection saved the system, so the stored one wins.
    final storedSystem = switch (existing == null ? null : await _hosts.getAll()) {
      Ok(value: final hosts) => hosts.where((h) => h.id == existing!.id).firstOrNull?.system,
      _ => existing?.system,
    };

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
      protocol: draft.telnet ? Protocol.telnet : Protocol.ssh,
      terminalTheme: draft.terminalTheme,
      terminalFont: draft.terminalFont,
      encoding: draft.encoding,
      environment: environment,
      system: address.value == existing?.address ? storedSystem : null,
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
