import '../../../core/result.dart';
import '../../vault/domain/vault_store.dart';
import '../domain/entities/snippet.dart';
import '../domain/repositories/snippet_repository.dart';

class VaultSnippetRepository implements SnippetRepository {
  const VaultSnippetRepository(this._store);

  static const _collection = 'snippets';

  final VaultStore _store;

  @override
  Future<Result<List<Snippet>>> getAll() async => switch (await _store.readCollection(_collection)) {
    Ok(value: final records) => Ok([
      for (final MapEntry(key: id, value: data) in records.entries)
        Snippet(
          id: id,
          name: data['name']! as String,
          command: data['command']! as String,
          runOnConnect: data['runOnConnect'] as bool? ?? false,
        ),
    ]),
    Err(:final failure) => Err(failure),
  };

  @override
  Future<Result<void>> save(Snippet snippet) => _store.put(_collection, snippet.id, {
    'name': snippet.name,
    'command': snippet.command,
    'runOnConnect': snippet.runOnConnect,
  });

  @override
  Future<Result<void>> delete(String id) => _store.remove(_collection, id);
}
