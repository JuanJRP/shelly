import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/sync/infrastructure/git/git_objects.dart';

Future<String> git(Directory repo, List<String> args, {List<int>? stdin}) async {
  final process = await Process.start('git', args, workingDirectory: repo.path);
  if (stdin != null) process.stdin.add(stdin);
  await process.stdin.close();
  final out = await process.stdout.transform(utf8.decoder).join();
  final err = await process.stderr.transform(utf8.decoder).join();
  if (await process.exitCode != 0) throw StateError('git ${args.join(' ')}: $err');
  return out.trim();
}

Future<Uint8List> gitBytes(Directory repo, List<String> args, String stdin) async {
  final process = await Process.start('git', args, workingDirectory: repo.path);
  process.stdin.write(stdin);
  await process.stdin.close();
  final bytes = await process.stdout.fold(BytesBuilder(), (b, chunk) => b..add(chunk));
  await process.exitCode;
  return bytes.toBytes();
}

void main() {
  late Directory repo;

  setUp(() async {
    repo = await Directory.systemTemp.createTemp('shelly-git');
    await git(repo, ['init', '-q', '-b', 'main']);
    await git(repo, ['config', 'user.email', 't@t']);
    await git(repo, ['config', 'user.name', 't']);
  });

  tearDown(() => repo.delete(recursive: true));

  test('reads packs from git, deltas included', () async {
    final file = File('${repo.path}/shelly.vault');
    final lines = [for (var i = 0; i < 400; i++) 'line $i of a file that changes a little each commit'];
    for (var round = 0; round < 4; round++) {
      lines[round * 50] = 'changed in round $round';
      await file.writeAsString(lines.join('\n'));
      await File('${repo.path}/README').writeAsString('readme $round');
      await git(repo, ['add', '.']);
      await git(repo, ['commit', '-q', '-m', 'round $round']);
    }
    final shas = (await git(repo, ['rev-list', '--objects', '--all'])).split('\n').map((l) => l.split(' ').first);
    final pack = await gitBytes(repo, ['pack-objects', '--stdout', '--window=10', '--depth=5'], '${shas.join('\n')}\n');

    final objects = parsePack(pack);

    expect(objects.keys, unorderedEquals(shas));
    final head = await git(repo, ['rev-parse', 'HEAD']);
    final tree = commitTree(objects[head]!)!;
    expect(tree, await git(repo, ['rev-parse', 'HEAD^{tree}']));
    final blob = parseTree(objects[tree]!.data).firstWhere((e) => e.name == 'shelly.vault').sha;
    expect(utf8.decode(objects[blob]!.data), lines.join('\n'));
  });

  test('builds objects and a pack that git accepts', () async {
    final blob = (type: GitObjectType.blob, data: Uint8List.fromList(utf8.encode('hello')));
    final tree = buildTree([
      (mode: '100644', name: 'shelly.vault', sha: objectSha(blob)),
      (mode: '40000', name: 'docs', sha: '4b825dc642cb6eb9a060e54bf8d69288fbee4904'),
    ]);
    final commit = buildCommit(tree: objectSha(tree), message: 'Sync', time: DateTime.utc(2026));
    final pack = buildPack([blob, tree, commit]);

    await git(repo, ['unpack-objects'], stdin: pack);

    expect(await git(repo, ['hash-object', '--stdin'], stdin: utf8.encode('hello')), objectSha(blob));
    expect(await git(repo, ['cat-file', '-t', objectSha(commit)]), 'commit');
    expect(await git(repo, ['ls-tree', '--name-only', objectSha(tree)]), 'docs\nshelly.vault');
  });
}
