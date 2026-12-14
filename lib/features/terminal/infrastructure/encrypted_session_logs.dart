import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/failure.dart';
import '../../../core/id.dart';
import '../../../core/result.dart';
import '../domain/session_log.dart';
import '../../../core/i18n.dart';

/// One file per session made of AES-256-GCM records, each prefixed by its length. The first record holds the
/// title and start time; the rest is output in the order it arrived. The key lives in the Keystore.
class EncryptedSessionLogs implements SessionLogStore {
  EncryptedSessionLogs({this._storage = const FlutterSecureStorage(), this._root = getApplicationSupportDirectory});

  static const _keyName = 'session_log_key';

  final FlutterSecureStorage _storage;
  final Future<Directory> Function() _root;
  final _cipher = AesGcm.with256bits();
  Future<SecretKey>? _key;

  Future<SecretKey> get _secretKey => _key ??= () async {
    final saved = await _storage.read(key: _keyName);
    if (saved != null) return SecretKey(base64.decode(saved));
    final key = await _cipher.newSecretKey();
    await _storage.write(key: _keyName, value: base64.encode(await key.extractBytes()));
    return key;
  }();

  Future<Directory> _directory() async {
    final directory = Directory('${(await _root()).path}/session_logs');
    await directory.create(recursive: true);
    return directory;
  }

  Future<Uint8List> _seal(List<int> clear) async {
    final box = await _cipher.encrypt(clear, secretKey: await _secretKey);
    final sealed = box.concatenation();
    return (BytesBuilder(copy: false)
          ..add((ByteData(4)..setUint32(0, sealed.length)).buffer.asUint8List())
          ..add(sealed))
        .takeBytes();
  }

  Future<List<int>> _open(List<int> sealed) async => _cipher.decrypt(
    SecretBox.fromConcatenation(sealed, nonceLength: _cipher.nonceLength, macLength: _cipher.macAlgorithm.macLength),
    secretKey: await _secretKey,
  );

  /// Decrypts records from the start of [file]; [limit] stops after that many.
  Future<List<List<int>>> _records(File file, {int? limit}) async {
    final bytes = await file.readAsBytes();
    final records = <List<int>>[];
    var at = 0;
    while (at + 4 <= bytes.length && (limit == null || records.length < limit)) {
      final length = ByteData.sublistView(bytes, at, at + 4).getUint32(0);
      // A record cut short by the app being killed mid-write is the end of the log.
      if (at + 4 + length > bytes.length) break;
      records.add(await _open(Uint8List.sublistView(bytes, at + 4, at + 4 + length)));
      at += 4 + length;
    }
    return records;
  }

  @override
  Future<SessionLogWriter> start(String title) async {
    final file = File('${(await _directory()).path}/${newId()}.log');
    final header = jsonEncode({'title': title, 'started': DateTime.now().toIso8601String()});
    await file.writeAsBytes(await _seal(utf8.encode(header)));
    return _Writer(file, _seal);
  }

  @override
  Future<Result<List<SessionLogInfo>>> list() async {
    try {
      final logs = <SessionLogInfo>[];
      await for (final entry in (await _directory()).list()) {
        if (entry is! File || !entry.path.endsWith('.log')) continue;
        final header = await _records(entry, limit: 1);
        if (header.isEmpty) continue;
        final data = jsonDecode(utf8.decode(header.single)) as Map<String, Object?>;
        logs.add((
          id: entry.uri.pathSegments.last.replaceAll('.log', ''),
          title: data['title']! as String,
          started: DateTime.parse(data['started']! as String),
          size: await entry.length(),
        ));
      }
      return Ok(logs..sort((a, b) => b.started.compareTo(a.started)));
    } on Object catch (e) {
      return Err(StorageFailure(tr('No se pudieron leer los registros ({0})', [e])));
    }
  }

  @override
  Future<Result<String>> read(String id) async {
    try {
      final records = await _records(File('${(await _directory()).path}/$id.log'));
      return Ok(utf8.decode([for (final record in records.skip(1)) ...record], allowMalformed: true));
    } on Object catch (e) {
      return Err(StorageFailure(tr('No se pudo leer el registro ({0})', [e])));
    }
  }

  @override
  Future<void> delete(String id) async {
    final file = File('${(await _directory()).path}/$id.log');
    if (await file.exists()) await file.delete();
  }
}

/// Output is gathered and written every couple of seconds, so a busy session does not write on every chunk.
class _Writer implements SessionLogWriter {
  _Writer(this._file, this._seal) {
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _flush());
  }

  static const _flushAt = 64 * 1024;

  final File _file;
  final Future<Uint8List> Function(List<int> clear) _seal;
  final _buffer = BytesBuilder(copy: false);
  late final Timer _timer;
  Future<void> _writing = Future.value();

  @override
  void add(List<int> output) {
    _buffer.add(output);
    if (_buffer.length >= _flushAt) _flush();
  }

  void _flush() {
    if (_buffer.isEmpty) return;
    final chunk = _buffer.takeBytes();
    _writing = _writing.then((_) async {
      await _file.writeAsBytes(await _seal(chunk), mode: FileMode.append, flush: true);
    });
  }

  @override
  Future<void> close() {
    _timer.cancel();
    _flush();
    return _writing;
  }
}
