import '../../../../core/failure.dart';
import '../../../../core/id.dart';
import '../../../../core/result.dart';
import '../../../hosts/domain/value_objects/hostname.dart';
import '../../../hosts/domain/value_objects/port.dart';
import '../../domain/entities/port_forward_rule.dart';
import '../../domain/repositories/port_forward_repository.dart';
import '../../domain/services/ssh_connector.dart';
import '../../../../core/i18n.dart';

typedef PortForwardDraft = ({
  ForwardType type,
  String bindAddress,
  String bindPort,
  String destinationHost,
  String destinationPort,
});

String describeForward(PortForwardRule rule) {
  final bind = rule.bindAddress == '127.0.0.1'
      ? '${rule.bindPort.value}'
      : '${rule.bindAddress}:${rule.bindPort.value}';
  final destination = '${rule.destinationHost?.value}:${rule.destinationPort?.value}';
  return switch (rule.type) {
    ForwardType.local => tr('Local {0} → {1}', [bind, destination]),
    ForwardType.remote => tr('Remoto {0} → {1}', [bind, destination]),
    ForwardType.dynamic => tr('Dinámico (SOCKS) {0}', [bind]),
  };
}

class LoadPortForwards {
  const LoadPortForwards(this._rules);

  final PortForwardRepository _rules;

  Future<Result<List<PortForwardRule>>> call(String hostId) async => switch (await _rules.getAll()) {
    Ok(:final value) => Ok(
      [
        for (final rule in value)
          if (rule.hostId == hostId) rule,
      ]..sort((a, b) => a.bindPort.value.compareTo(b.bindPort.value)),
    ),
    Err(:final failure) => Err(failure),
  };
}

class SavePortForward {
  const SavePortForward(this._rules);

  final PortForwardRepository _rules;

  Future<Result<PortForwardRule>> call(String hostId, PortForwardDraft draft, {PortForwardRule? existing}) async {
    final bindPort = Port.create(int.tryParse(draft.bindPort.trim()) ?? 0);
    if (bindPort is! Ok<Port>) {
      return Err(ValidationFailure(tr('El puerto debe estar entre 1 y 65535'), field: 'bindPort'));
    }
    Hostname? destinationHost;
    Port? destinationPort;
    if (draft.type != ForwardType.dynamic) {
      switch (Hostname.create(draft.destinationHost)) {
        case Ok(:final value):
          destinationHost = value;
        case Err():
          return Err(ValidationFailure(tr('Escribe a dónde se conecta'), field: 'destinationHost'));
      }
      switch (Port.create(int.tryParse(draft.destinationPort.trim()) ?? 0)) {
        case Ok(:final value):
          destinationPort = value;
        case Err():
          return Err(ValidationFailure(tr('El puerto debe estar entre 1 y 65535'), field: 'destinationPort'));
      }
    }
    final bindAddress = draft.bindAddress.trim();
    final rule = PortForwardRule(
      id: existing?.id ?? newId(),
      hostId: hostId,
      type: draft.type,
      bindAddress: bindAddress.isEmpty ? '127.0.0.1' : bindAddress,
      bindPort: bindPort.value,
      destinationHost: destinationHost,
      destinationPort: destinationPort,
    );
    return switch (await _rules.save(rule)) {
      Ok() => Ok(rule),
      Err(:final failure) => Err(failure),
    };
  }
}

/// Starts every rule of [hostId] on [session]; one failing does not stop the others.
class StartPortForwards {
  const StartPortForwards(this._load);

  final LoadPortForwards _load;

  Future<List<(PortForwardRule, Result<void>)>> call(String hostId, ShellSession session) async {
    final rules = switch (await _load(hostId)) {
      Ok(:final value) => value,
      Err() => const <PortForwardRule>[],
    };
    return [for (final rule in rules) (rule, await session.startForward(rule))];
  }
}
