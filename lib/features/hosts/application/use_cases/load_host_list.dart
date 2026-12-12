import '../../../../core/result.dart';
import '../../domain/entities/group.dart';
import '../../domain/entities/host.dart';
import '../../domain/repositories/group_repository.dart';
import '../../domain/repositories/host_repository.dart';

typedef HostSection = ({Group? group, List<Host> hosts});

class LoadHostList {
  const LoadHostList(this._hosts, this._groups);

  final HostRepository _hosts;
  final GroupRepository _groups;

  /// Groups sorted by name with their hosts sorted by alias; hosts without a group come last.
  Future<Result<List<HostSection>>> call() async {
    final List<Host> hosts;
    final List<Group> groups;
    switch ((await _hosts.getAll(), await _groups.getAll())) {
      case (Ok(value: final h), Ok(value: final g)):
        hosts = h;
        groups = g;
      case (Err(:final failure), _) || (_, Err(:final failure)):
        return Err(failure);
    }

    int byAlias(Host a, Host b) => a.alias.toLowerCase().compareTo(b.alias.toLowerCase());
    final knownGroupIds = {for (final g in groups) g.id};
    final sortedGroups = [...groups]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return Ok([
      for (final group in sortedGroups)
        if (hosts.where((h) => h.groupId == group.id).toList()..sort(byAlias) case final grouped
            when grouped.isNotEmpty)
          (group: group, hosts: grouped),
      if (hosts.where((h) => !knownGroupIds.contains(h.groupId)).toList()..sort(byAlias) case final ungrouped
          when ungrouped.isNotEmpty)
        (group: null, hosts: ungrouped),
    ]);
  }
}

/// Hosts matching [query] (alias, address, user or tag) and carrying [tag]; empty sections are dropped.
List<HostSection> filterHostSections(List<HostSection> sections, {String query = '', String? tag}) {
  final needle = query.trim().toLowerCase();
  bool matches(Host host) =>
      (tag == null || host.tags.contains(tag)) &&
      (needle.isEmpty ||
          [
            host.alias,
            host.address.value,
            host.username ?? '',
            ...host.tags,
          ].any((t) => t.toLowerCase().contains(needle)));
  return [
    for (final section in sections)
      if (section.hosts.where(matches).toList() case final hosts when hosts.isNotEmpty)
        (group: section.group, hosts: hosts),
  ];
}

List<String> hostTags(List<HostSection> sections) =>
    ({for (final section in sections) ...section.hosts.expand((h) => h.tags)}.toList()..sort());
