final _variable = RegExp(r'\{\{\s*([^{}\s]+)\s*\}\}');

/// Variable names in [command] (`{{servicio}}`), in order of first use.
List<String> snippetVariables(String command) => {for (final m in _variable.allMatches(command)) m[1]!}.toList();

String fillSnippet(String command, Map<String, String> values) =>
    command.replaceAllMapped(_variable, (m) => values[m[1]!] ?? m[0]!);
