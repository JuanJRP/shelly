import 'dart:convert';
import 'dart:io';

import '../domain/updates.dart';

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
      if (response.statusCode != HttpStatus.ok) throw HttpException('GitHub respondió ${response.statusCode}');
      final data = jsonDecode(body) as Map<String, Object?>;
      final apk = (data['assets'] as List? ?? const [])
          .cast<Map<String, Object?>>()
          .map((asset) => asset['browser_download_url'] as String)
          .where((url) => url.endsWith('.apk'))
          .firstOrNull;
      return (
        version: data['tag_name'] as String,
        download: Uri.parse(Platform.isAndroid && apk != null ? apk : data['html_url'] as String),
      );
    } finally {
      client.close();
    }
  }
}
