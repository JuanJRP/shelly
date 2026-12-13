/// Follows what the user types on the current command line. Arrows, history and other escape sequences
/// change the line in ways only the shell knows, so after one the line is unknown until the next Enter.
class CommandLine {
  final _typed = StringBuffer();
  var _known = true;

  /// The line so far; null when it cannot be known.
  String? get text => _known ? _typed.toString() : null;

  /// Takes keyboard input; returns the finished line when it contains Enter, null otherwise.
  String? input(String data) {
    String? finished;
    for (final rune in data.runes) {
      switch (rune) {
        case 0x0d || 0x0a:
          finished = text;
          _reset();
        case 0x7f || 0x08:
          final kept = _typed.toString();
          _typed.clear();
          if (kept.isNotEmpty) _typed.write(String.fromCharCodes(kept.runes.take(kept.runes.length - 1)));
        case 0x03 || 0x15:
          _reset();
        case 0x1b || 0x09 || < 0x20:
          _known = false;
        default:
          _typed.writeCharCode(rune);
      }
    }
    return finished;
  }

  void _reset() {
    _typed.clear();
    _known = true;
  }
}

/// Newest first, without repeats, at most [limit].
List<String> remember(List<String> history, String command, {int limit = 200}) {
  final trimmed = command.trim();
  if (trimmed.isEmpty) return history;
  return [trimmed, ...history.where((c) => c != trimmed)].take(limit).toList();
}

/// Commands that start with what is typed: the host's history first, then snippets.
List<String> suggestCommands(String typed, List<String> history, List<String> snippets, {int max = 3}) {
  if (typed.trim().isEmpty) return const [];
  return {
    for (final command in [...history, ...snippets])
      if (command.startsWith(typed) && command != typed) command,
  }.take(max).toList();
}

abstract interface class CommandHistoryStore {
  Future<List<String>> load(String hostId);

  Future<void> save(String hostId, List<String> history);
}
