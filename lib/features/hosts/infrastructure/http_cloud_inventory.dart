import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pointycastle/digests/sha256.dart';
import 'package:pointycastle/macs/hmac.dart';
import 'package:pointycastle/api.dart' show KeyParameter;

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../domain/cloud_inventory.dart';
import '../domain/host_imports.dart';
import '../../../core/i18n.dart';

class HttpCloudInventory implements CloudInventory {
  const HttpCloudInventory();

  static const _timeout = Duration(seconds: 20);

  @override
  Future<Result<List<ImportedHost>>> list(CloudProvider provider, Map<String, String> credentials) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      return Ok(switch (provider) {
        CloudProvider.digitalOcean => await _digitalOcean(client, credentials['token']!),
        CloudProvider.aws => await _aws(client, credentials),
        CloudProvider.azure => await _azure(client, credentials),
      });
    } on _ApiError catch (e) {
      return Err(ConnectionFailure('${provider.label}: ${e.message}'));
    } on SocketException catch (e) {
      return Err(ConnectionFailure(tr('{0} no respondió ({1})', [provider.label, e.osError?.message ?? e.message])));
    } on HandshakeException {
      return Err(ConnectionFailure(tr('{0}: no se pudo verificar el certificado', [provider.label])));
    } finally {
      client.close();
    }
  }

  Future<List<ImportedHost>> _digitalOcean(HttpClient client, String token) async {
    final hosts = <ImportedHost>[];
    Uri? next = Uri.parse('https://api.digitalocean.com/v2/droplets?per_page=200');
    while (next != null) {
      final page = await _json(client, 'GET', next, {'Authorization': 'Bearer ${token.trim()}'});
      hosts.addAll(digitalOceanHosts(page));
      final pages = (page['links'] as Map<String, Object?>?)?['pages'] as Map<String, Object?>?;
      next = pages?['next'] == null ? null : Uri.parse(pages!['next']! as String);
    }
    return hosts;
  }

  Future<List<ImportedHost>> _aws(HttpClient client, Map<String, String> credentials) async {
    final region = credentials['region']!.trim();
    final host = 'ec2.$region.amazonaws.com';
    final hosts = <ImportedHost>[];
    String? nextToken;
    do {
      final query = {'Action': 'DescribeInstances', 'Version': '2016-11-15', 'NextToken': ?nextToken};
      final sessionToken = credentials['sessionToken']?.trim();
      final headers = {
        'host': host,
        'x-amz-date': amzDate(DateTime.now().toUtc()),
        if (sessionToken != null && sessionToken.isNotEmpty) 'x-amz-security-token': sessionToken,
      };
      headers['authorization'] = signV4(
        method: 'GET',
        path: '/',
        query: query,
        headers: headers,
        payload: const [],
        accessKey: credentials['accessKey']!.trim(),
        secretKey: credentials['secretKey']!.trim(),
        region: region,
        service: 'ec2',
      );
      final body = await _send(client, 'GET', Uri.https(host, '/', query), headers..remove('host'));
      hosts.addAll(ec2Hosts(body));
      nextToken = RegExp(r'<nextToken>([^<]+)</nextToken>').firstMatch(body)?[1];
    } while (nextToken != null);
    return hosts;
  }

  Future<List<ImportedHost>> _azure(HttpClient client, Map<String, String> credentials) async {
    final token = await _json(
      client,
      'POST',
      Uri.https('login.microsoftonline.com', '/${credentials['tenant']!.trim()}/oauth2/v2.0/token'),
      {'Content-Type': 'application/x-www-form-urlencoded'},
      body: Uri(
        queryParameters: {
          'grant_type': 'client_credentials',
          'client_id': credentials['clientId']!.trim(),
          'client_secret': credentials['clientSecret']!.trim(),
          'scope': 'https://management.azure.com/.default',
        },
      ).query,
    );
    final auth = {'Authorization': 'Bearer ${token['access_token']}'};
    final subscription = credentials['subscription']!.trim();
    Future<List<Map<String, Object?>>> all(String provider, String apiVersion) async {
      final items = <Map<String, Object?>>[];
      Uri? next = Uri.https('management.azure.com', '/subscriptions/$subscription/providers/$provider', {
        'api-version': apiVersion,
      });
      while (next != null) {
        final page = await _json(client, 'GET', next, auth);
        items.addAll((page['value'] as List<Object?>? ?? const []).cast<Map<String, Object?>>());
        next = page['nextLink'] == null ? null : Uri.parse(page['nextLink']! as String);
      }
      return items;
    }

    return azureHosts(
      await all('Microsoft.Compute/virtualMachines', '2024-07-01'),
      await all('Microsoft.Network/networkInterfaces', '2024-05-01'),
      await all('Microsoft.Network/publicIPAddresses', '2024-05-01'),
    );
  }

  Future<Map<String, Object?>> _json(
    HttpClient client,
    String method,
    Uri uri,
    Map<String, String> headers, {
    String? body,
  }) async => jsonDecode(await _send(client, method, uri, headers, body: body)) as Map<String, Object?>;

  Future<String> _send(HttpClient client, String method, Uri uri, Map<String, String> headers, {String? body}) async {
    final request = await client.openUrl(method, uri).timeout(_timeout);
    headers.forEach(request.headers.set);
    if (body != null) request.write(body);
    final response = await request.close().timeout(_timeout);
    final text = await response.transform(utf8.decoder).join();
    if (response.statusCode >= 400) throw _ApiError(_explain(response.statusCode, text));
    return text;
  }

  static String _explain(int status, String body) {
    final detail =
        RegExp(r'"(?:message|error_description)"\s*:\s*"([^"]+)"').firstMatch(body)?[1] ??
        RegExp(r'<Message>([^<]+)</Message>').firstMatch(body)?[1];
    final reason = switch (status) {
      401 || 403 => tr('credenciales rechazadas'),
      404 => tr('no encontrado'),
      _ => 'error $status',
    };
    return detail == null ? reason : '$reason ($detail)';
  }
}

class _ApiError implements Exception {
  const _ApiError(this.message);

  final String message;
}

String amzDate(DateTime utc) =>
    '${utc.toIso8601String().replaceAll(RegExp(r'[-:]'), '').split('.').first.replaceAll('Z', '')}Z';

/// The `Authorization` header of AWS Signature Version 4. Every entry of [headers] is signed; it must hold
/// `host` and `x-amz-date`.
String signV4({
  required String method,
  required String path,
  required Map<String, String> query,
  required Map<String, String> headers,
  required List<int> payload,
  required String accessKey,
  required String secretKey,
  required String region,
  required String service,
}) {
  String encode(String s) => Uri.encodeQueryComponent(s).replaceAll('+', '%20').replaceAll('%7E', '~');
  final sortedQuery = (query.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
      .map((e) => '${encode(e.key)}=${encode(e.value)}')
      .join('&');
  final names = headers.keys.map((k) => k.toLowerCase()).toList()..sort();
  final lowered = {for (final e in headers.entries) e.key.toLowerCase(): e.value.trim()};
  final signedHeaders = names.join(';');
  final canonical = [
    method,
    path,
    sortedQuery,
    for (final name in names) '$name:${lowered[name]}',
    '',
    signedHeaders,
    _hex(_sha256(payload)),
  ].join('\n');
  final date = lowered['x-amz-date']!;
  final scope = '${date.substring(0, 8)}/$region/$service/aws4_request';
  final toSign = ['AWS4-HMAC-SHA256', date, scope, _hex(_sha256(utf8.encode(canonical)))].join('\n');
  var key = _hmac(utf8.encode('AWS4$secretKey'), utf8.encode(date.substring(0, 8)));
  for (final part in [region, service, 'aws4_request']) {
    key = _hmac(key, utf8.encode(part));
  }
  final signature = _hex(_hmac(key, utf8.encode(toSign)));
  return 'AWS4-HMAC-SHA256 Credential=$accessKey/$scope, SignedHeaders=$signedHeaders, Signature=$signature';
}

Uint8List _sha256(List<int> data) => SHA256Digest().process(Uint8List.fromList(data));

Uint8List _hmac(List<int> key, List<int> data) =>
    (HMac(SHA256Digest(), 64)..init(KeyParameter(Uint8List.fromList(key)))).process(Uint8List.fromList(data));

String _hex(List<int> bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
