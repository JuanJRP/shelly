import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../domain/updates.dart';
import '../../../core/i18n.dart';

class GitHubReleaseSource implements ReleaseSource {
  const GitHubReleaseSource();

  static final _latest = Uri.https('api.github.com', '/repos/JuanJRP/shelly/releases/latest');

  @override
  Future<AppRelease?> latest() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(_latest);
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.userAgentHeader, 'Shelly');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode == HttpStatus.notFound) return null;
      if (response.statusCode != HttpStatus.ok) throw HttpException(tr('GitHub respondió {0}', [response.statusCode]));
      final data = jsonDecode(body) as Map<String, Object?>;
      final apks = (data['assets'] as List? ?? const [])
          .cast<Map<String, Object?>>()
          .map((asset) => asset['browser_download_url'] as String)
          .where((url) => url.endsWith('.apk'))
          .toList();
      final apk = Platform.isAndroid ? pickApk(apks, await _abis()) : null;
      return (
        version: data['tag_name'] as String,
        download: Uri.parse(Platform.isAndroid && apk != null ? apk : data['html_url'] as String),
      );
    } finally {
      client.close();
    }
  }

  static Future<List<String>> _abis() async =>
      await const MethodChannel('shelly/update').invokeListMethod<String>('abis') ?? const [];
}

/// Releases ship one APK per ABI, named `shelly-vX.Y.Z-<abi>.apk`. [abis] is the device's list, best first.
String? pickApk(List<String> apks, List<String> abis) {
  for (final abi in abis) {
    final match = apks.where((url) => url.endsWith('-$abi.apk')).firstOrNull;
    if (match != null) return match;
  }
  return apks.firstOrNull;
}
