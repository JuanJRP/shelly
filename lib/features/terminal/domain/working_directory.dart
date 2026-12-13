/// The folder in an OSC 7 report (`file://host/path`), which shells like fish, zsh with some themes and
/// bash with `PROMPT_COMMAND` send after each command; null for any other sequence.
String? directoryFromOsc7(String code, List<String> args) {
  if (code != '7' || args.isEmpty) return null;
  // The parser splits on `;`, which a path may contain.
  final uri = Uri.tryParse(args.join(';'));
  if (uri == null || uri.scheme != 'file' || uri.path.isEmpty) return null;
  try {
    return Uri.decodeComponent(uri.path);
  } on ArgumentError {
    return null;
  }
}
