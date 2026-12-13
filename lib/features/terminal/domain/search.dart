typedef TextMatch = ({int row, int column, int length});

/// Case-insensitive matches of [query] in [lines], top to bottom.
// shortcut: lines are searched one by one, so a match split by the terminal's soft wrap is missed; join wrapped
// lines first if that turns out to matter.
List<TextMatch> findMatches(List<String> lines, String query) {
  final needle = query.toLowerCase();
  if (needle.isEmpty) return const [];
  return [
    for (final (row, line) in lines.indexed)
      for (
        var column = line.toLowerCase().indexOf(needle);
        column >= 0;
        column = line.toLowerCase().indexOf(needle, column + 1)
      )
        (row: row, column: column, length: needle.length),
  ];
}
