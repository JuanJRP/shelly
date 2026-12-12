import '../../../../core/result.dart';
import '../entities/snippet.dart';

abstract interface class SnippetRepository {
  Future<Result<List<Snippet>>> getAll();

  Future<Result<void>> save(Snippet snippet);

  Future<Result<void>> delete(String id);
}
