import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/updates.dart';
import '../../../core/i18n.dart';

class ApkUpdateInstaller implements UpdateInstaller {
  const ApkUpdateInstaller();

  static const _channel = MethodChannel('shelly/update');

  @override
  Future<bool> install(AppRelease release, {required void Function(double progress) onProgress}) async {
    if (await _channel.invokeMethod<bool>('canInstall') != true) {
      await _channel.invokeMethod<void>('allowInstall');
      return false;
    }
    // Under the cache folder the FileProvider in AndroidManifest.xml shares with the installer.
    final folder = Directory('${(await getTemporaryDirectory()).path}/updates');
    await folder.create(recursive: true);
    final apk = File('${folder.path}/shelly.apk');

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(release.download);
      request.headers.set(HttpHeaders.userAgentHeader, 'Shelly');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) throw HttpException(tr('GitHub respondió {0}', [response.statusCode]));
      final total = response.contentLength;
      var received = 0;
      final sink = apk.openWrite();
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) onProgress(received / total);
        }
      } finally {
        await sink.close();
      }
    } finally {
      client.close();
    }
    await _channel.invokeMethod<void>('install', apk.path);
    return true;
  }
}
