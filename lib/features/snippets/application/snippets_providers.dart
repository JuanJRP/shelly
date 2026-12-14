import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/failure.dart';
import '../../../core/id.dart';
import '../../../core/result.dart';
import '../domain/entities/snippet.dart';
import '../domain/repositories/snippet_repository.dart';
import '../domain/snippet_template.dart';
import '../../../core/i18n.dart';

// Bound in app/dependencies.dart.
final snippetRepositoryProvider = Provider<SnippetRepository>(
  (_) => throw UnimplementedError('snippetRepositoryProvider must be overridden'),
);

typedef SnippetDraft = ({String name, String command, bool runOnConnect});

class SaveSnippet {
  const SaveSnippet(this._snippets);

  final SnippetRepository _snippets;

  Future<Result<Snippet>> call(SnippetDraft draft, {Snippet? existing}) async {
    final name = draft.name.trim();
    final command = draft.command.trim();
    if (name.isEmpty) return Err(ValidationFailure(tr('Ponle un nombre'), field: 'name'));
    if (command.isEmpty) return Err(ValidationFailure(tr('Escribe el comando'), field: 'command'));
    final snippet = Snippet(
      id: existing?.id ?? newId(),
      name: name,
      command: command,
      runOnConnect: draft.runOnConnect,
    );
    return switch (await _snippets.save(snippet)) {
      Ok() => Ok(snippet),
      Err(:final failure) => Err(failure),
    };
  }
}

/// What to type into a fresh session: the host's own startup command, then every "al conectar" snippet.
/// Snippets with variables are left out, since nobody may be there to fill them in.
class LoadOnConnectCommands {
  const LoadOnConnectCommands(this._snippets);

  final SnippetRepository _snippets;

  Future<List<String>> call({String? startupCommand}) async {
    final snippets = switch (await _snippets.getAll()) {
      Ok(:final value) => value,
      Err() => const <Snippet>[],
    };
    return [
      if (startupCommand != null && startupCommand.trim().isNotEmpty) startupCommand.trim(),
      for (final snippet in snippets..sort((a, b) => a.name.compareTo(b.name)))
        if (snippet.runOnConnect && snippetVariables(snippet.command).isEmpty) snippet.command,
    ];
  }
}

final saveSnippetProvider = Provider((ref) => SaveSnippet(ref.watch(snippetRepositoryProvider)));
final loadOnConnectCommandsProvider = Provider((ref) => LoadOnConnectCommands(ref.watch(snippetRepositoryProvider)));
