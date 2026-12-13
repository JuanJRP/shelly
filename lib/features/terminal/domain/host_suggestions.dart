import '../../hosts/domain/entities/host.dart';

/// Saved hosts that match what is typed in quick connect, best first; none once it is exactly an alias.
/// Only the part after `@` is matched, so `juan@na` still finds `nas`.
List<Host> suggestHosts(List<Host> hosts, String typed, {int max = 4}) {
  final text = typed.trim().toLowerCase();
  final needle = text.substring(text.lastIndexOf('@') + 1);
  if (needle.isEmpty || hosts.any((h) => h.alias.toLowerCase() == text)) return const [];
  int? rank(Host host) {
    final alias = host.alias.toLowerCase();
    if (alias.startsWith(needle)) return 0;
    if (alias.contains(needle)) return 1;
    if (host.address.value.toLowerCase().contains(needle)) return 2;
    if (host.username?.toLowerCase().contains(needle) ?? false) return 3;
    return null;
  }

  final ranked = [
    for (final host in hosts)
      if (rank(host) case final r?) (rank: r, host: host),
  ]..sort((a, b) => a.rank != b.rank ? a.rank - b.rank : a.host.alias.compareTo(b.host.alias));
  return [for (final r in ranked.take(max)) r.host];
}
