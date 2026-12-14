import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../domain/host_imports.dart';
import '../domain/lan_discovery.dart';
import '../../../core/i18n.dart';

class SocketLanScanner implements LanScanner {
  const SocketLanScanner();

  static const _connectTimeout = Duration(milliseconds: 700);
  static const _bannerTimeout = Duration(seconds: 2);
  static const _parallel = 64;

  @override
  Future<Result<List<ImportedHost>>> scan() async {
    final List<NetworkInterface> interfaces;
    try {
      interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    } on SocketException catch (e) {
      return Err(ConnectionFailure(tr('No se pudieron leer las redes del dispositivo ({0})', [e.message])));
    }
    final targets = {
      for (final interface in interfaces)
        for (final address in interface.addresses) ...neighbours(address.address),
    }.toList();
    if (targets.isEmpty) return Err(ConnectionFailure(tr('No hay una red local privada conectada')));

    final found = <ImportedHost>[];
    for (var start = 0; start < targets.length; start += _parallel) {
      final batch = targets.sublist(start, (start + _parallel).clamp(0, targets.length));
      for (final host in await Future.wait(batch.map(_probe))) {
        if (host != null) found.add(host);
      }
    }
    return Ok(found);
  }

  Future<ImportedHost?> _probe(String address) async {
    final Socket socket;
    try {
      socket = await Socket.connect(address, 22, timeout: _connectTimeout);
    } on SocketException {
      return null;
    }
    try {
      final banner = await socket
          .cast<List<int>>()
          .transform(latin1.decoder)
          .firstWhere((chunk) => chunk.isNotEmpty)
          .timeout(_bannerTimeout);
      if (!banner.startsWith('SSH-')) return null;
    } on Object {
      return null;
    } finally {
      socket.destroy();
    }
    String? name;
    try {
      name = (await InternetAddress(address).reverse().timeout(_bannerTimeout)).host;
    } on Object {
      name = null;
    }
    return (alias: lanAlias(address, name), address: address, port: 22, username: null);
  }
}
