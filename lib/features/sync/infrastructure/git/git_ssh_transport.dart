import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../domain/sync.dart';
import 'git_objects.dart';
import 'git_protocol.dart';
import '../../../../core/i18n.dart';

class GitSshTransport implements GitTransport {
  const GitSshTransport();

  @override
  SyncBackend open(GitTarget target, {required String privateKey, required HostKeyCheck verifyHostKey}) =>
      _GitBackend(target, privateKey, verifyHostKey);
}

/// The synced file is `shelly.vault` at the root of the default branch. Fetches are shallow (depth 1); each
/// write is one commit on top of what was read, so the history keeps every version.
class _GitBackend implements VersionedBackend {
  _GitBackend(this._target, this._privateKey, this._verifyHostKey);

  final GitTarget _target;
  final String _privateKey;
  final HostKeyCheck _verifyHostKey;

  String? _branch;
  String? _head;
  List<TreeEntry> _rootTree = const [];

  @override
  Future<Result<Uint8List?>> read() => _guard(() async {
    final objects = await _fetch(1);
    final head = _head;
    if (objects == null || head == null) {
      _rootTree = const [];
      return const Ok(null);
    }
    final tree = commitTree(objects[head] ?? (throw _GitError(tr('el commit no vino en el pack'))));
    _rootTree = parseTree(objects[tree]?.data ?? (throw _GitError(tr('el árbol no vino en el pack'))));
    return Ok(_fileIn(objects, tree));
  });

  @override
  Future<Result<List<SyncVersion>>> history(int count) => _guard(() async {
    final objects = await _fetch(count);
    final versions = <SyncVersion>[];
    var sha = _head;
    while (sha != null && versions.length < count) {
      final commit = objects?[sha];
      if (commit == null) break;
      final file = _fileIn(objects!, commitTree(commit));
      if (file != null) versions.add((time: commitTime(commit), file: file));
      sha = commitParent(commit);
    }
    return Ok(versions);
  });

  Uint8List? _fileIn(Map<String, GitObject> objects, String? tree) {
    final entries = tree == null ? null : objects[tree];
    if (entries == null) return null;
    final file = parseTree(entries.data).where((e) => e.name == syncFileName).firstOrNull;
    return file == null ? null : objects[file.sha]?.data;
  }

  /// Null for an empty repository. Servers without shallow support send the whole history.
  Future<Map<String, GitObject>?> _fetch(int depth) async {
    final (client, session) = await _exec('git-upload-pack');
    try {
      final reader = ByteReader(session.stdout);
      final advertised = await readAdvertisement(reader);
      _branch = _pickBranch(advertised);
      final head = _head = advertised.refs[_branch];
      if (head == null) {
        session.stdin.add(flushPkt);
        await session.stdin.close();
        return null;
      }

      final shallow = advertised.capabilities.contains('shallow');
      session.stdin
        ..add(pktLine('want $head ofs-delta no-progress${shallow ? ' shallow' : ''}\n'))
        ..add(shallow ? pktLine('deepen $depth\n') : Uint8List(0))
        ..add(flushPkt)
        ..add(pktLine('done\n'));
      await session.stdin.close();

      for (String? line; (line = await reader.readPktLine())?.startsWith('NAK') != true;) {
        if (line != null && line.startsWith('ERR')) throw _GitError(line.substring(4).trim());
      }
      return parsePack(await reader.readToEnd());
    } finally {
      unawaited(client.close());
    }
  }

  @override
  Future<Result<void>> write(Uint8List bytes) => _guard(() async {
    final branch = _branch ?? 'refs/heads/main';
    final blob = (type: GitObjectType.blob, data: bytes);
    final tree = buildTree([
      for (final entry in _rootTree)
        if (entry.name != syncFileName) entry,
      (mode: '100644', name: syncFileName, sha: objectSha(blob)),
    ]);
    final commit = buildCommit(tree: objectSha(tree), parent: _head, message: 'Sync from Shelly', time: DateTime.now());

    final (client, session) = await _exec('git-receive-pack');
    try {
      final reader = ByteReader(session.stdout);
      final advertised = await readAdvertisement(reader);
      if (advertised.refs[branch] != _head) return Err(RemoteChangedFailure());

      session.stdin
        ..add(pktLine('${_head ?? zeroSha} ${objectSha(commit)} $branch\x00report-status\n'))
        ..add(flushPkt)
        ..add(buildPack([blob, tree, commit]));
      await session.stdin.close();

      final unpack = await reader.readPktLine();
      if (unpack != 'unpack ok\n') throw _GitError('el servidor rechazó el pack: ${unpack?.trim()}');
      final status = (await reader.readPktLine())?.trim() ?? '';
      if (status.startsWith('ng ')) {
        return status.contains('fetch first') || status.contains('non-fast-forward')
            ? Err(RemoteChangedFailure())
            : Err(StorageFailure(tr('Git rechazó el cambio: {0}', [status.substring(3)])));
      }
      _head = objectSha(commit);
      return const Ok(null);
    } finally {
      unawaited(client.close());
    }
  });

  String _pickBranch(RefAdvertisement advertised) =>
      advertised.headTarget ??
      ['refs/heads/main', 'refs/heads/master'].firstWhere(advertised.refs.containsKey, orElse: () => 'refs/heads/main');

  /// A fresh connection per command: a sync is one read and at most one write, and nothing stays open after.
  Future<(SSHClient, SSHSession)> _exec(String command) async {
    final url = parseGitUrl(_target.url) ?? (throw _GitError(tr('la URL del repositorio no es válida')));
    final client = await _connect(url);
    try {
      return (client, await client.execute("$command '${url.path.replaceAll("'", r"'\''")}'"));
    } on Object {
      unawaited(client.close());
      rethrow;
    }
  }

  Future<SSHClient> _connect(GitUrl url) async {
    final socket = await SSHSocket.connect(url.host, url.port, timeout: const Duration(seconds: 15));
    final client = SSHClient(
      socket,
      username: url.user,
      identities: SSHKeyPair.fromPem(_privateKey),
      onVerifyHostKeyBlob: (_, fingerprint, hostKey) =>
          _verifyHostKey(url.host, url.port, SSHHostKey.getType(hostKey), utf8.decode(fingerprint)),
    );
    try {
      await client.authenticated;
    } on Object {
      unawaited(client.close());
      rethrow;
    }
    return client;
  }

  Future<Result<T>> _guard<T>(Future<Result<T>> Function() action) async {
    try {
      return await action().timeout(const Duration(minutes: 2));
    } on _GitError catch (e) {
      return Err(StorageFailure(tr('Git: {0}', [e.message])));
    } on SSHAuthFailError {
      return Err(StorageFailure(tr('El servidor Git rechazó la clave. ¿Está añadida al repositorio?')));
    } on SSHHostkeyError {
      return Err(StorageFailure(tr('La clave del servidor Git cambió; no se sincroniza')));
    } on SSHError catch (e) {
      return Err(StorageFailure(tr('Git: {0}', [e])));
    } on SocketException catch (e) {
      return Err(StorageFailure(tr('No se pudo conectar al servidor Git ({0})', [e.osError?.message ?? e.message])));
    } on TimeoutException {
      return Err(StorageFailure(tr('El servidor Git no respondió')));
    } on FormatException catch (e) {
      return Err(StorageFailure(tr('Respuesta de Git inesperada: {0}', [e.message])));
    }
  }
}

class _GitError implements Exception {
  const _GitError(this.message);

  final String message;
}
