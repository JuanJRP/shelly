import '../../../core/result.dart';
import 'host_imports.dart';

abstract interface class LanScanner {
  /// Machines on the device's local networks that answer like an SSH server on port 22.
  Future<Result<List<ImportedHost>>> scan();
}

/// The other addresses of [address]'s /24, when it is a private IPv4 one. Larger home and office networks are
/// still /24 around the device in practice, and a wider sweep would take minutes on a phone.
List<String> neighbours(String address) {
  final parts = address.split('.').map(int.tryParse).toList();
  if (parts.length != 4 || parts.any((p) => p == null || p < 0 || p > 255)) return const [];
  final [a, b, c, d] = parts.cast<int>();
  final private = a == 10 || (a == 172 && b >= 16 && b <= 31) || (a == 192 && b == 168);
  if (!private) return const [];
  return [
    for (var host = 1; host < 255; host++)
      if (host != d) '$a.$b.$c.$host',
  ];
}

/// A name for a found machine: its reverse DNS name without the local domain, or the address.
String lanAlias(String address, String? reverseName) {
  if (reverseName == null || reverseName.isEmpty || reverseName == address) return address;
  return reverseName.replaceFirst(RegExp(r'\.(local|lan|home|localdomain|home\.arpa)\.?$'), '');
}
