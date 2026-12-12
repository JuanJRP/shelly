import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../../vault/application/vault_providers.dart';
import '../application/snippets_providers.dart';
import '../domain/entities/snippet.dart';

final snippetsViewModelProvider = AsyncNotifierProvider<SnippetsViewModel, List<Snippet>>(SnippetsViewModel.new);

class SnippetsViewModel extends AsyncNotifier<List<Snippet>> {
  @override
  Future<List<Snippet>> build() async {
    ref.watch(vaultRevisionProvider);
    return switch (await ref.watch(snippetRepositoryProvider).getAll()) {
      Ok(:final value) => value..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
      Err(:final failure) => throw failure,
    };
  }

  Future<Result<Snippet>> save(SnippetDraft draft, {Snippet? existing}) async {
    final result = await ref.read(saveSnippetProvider)(draft, existing: existing);
    ref.invalidateSelf();
    return result;
  }

  Future<Result<void>> delete(String id) async {
    final result = await ref.read(snippetRepositoryProvider).delete(id);
    ref.invalidateSelf();
    return result;
  }
}
