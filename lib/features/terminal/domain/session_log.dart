import '../../../core/result.dart';

typedef SessionLogInfo = ({String id, String title, DateTime started, int size});

abstract interface class SessionLogWriter {
  void add(List<int> output);

  Future<void> close();
}

abstract interface class SessionLogStore {
  Future<SessionLogWriter> start(String title);

  /// Newest first.
  Future<Result<List<SessionLogInfo>>> list();

  /// The raw output, escape sequences included.
  Future<Result<String>> read(String id);

  Future<void> delete(String id);
}

final _escapes = RegExp(
  r'\x1b\[[0-?]*[ -/]*[@-~]' // CSI: colors, cursor moves
  r'|\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)' // OSC: window title and the like
  r'|\x1b[PX^_][^\x1b]*\x1b\\' // DCS and other strings
  r'|\x1b[()][0-9A-Za-z]' // character set selection
  r'|\x1b[^\[\]PX^_()]', // the rest of two-byte sequences
);

/// The output as plain text: escape sequences dropped, backspaces applied and lone carriage returns removed.
String plainText(String output) {
  final text = StringBuffer();
  for (final rune in output.replaceAll(_escapes, '').replaceAll('\r\n', '\n').runes) {
    switch (rune) {
      case 0x08:
        final kept = text.toString();
        text
          ..clear()
          ..write(kept.isEmpty ? '' : String.fromCharCodes(kept.runes.take(kept.runes.length - 1)));
      case 0x0d || 0x07 || 0x00:
        break;
      default:
        text.writeCharCode(rune);
    }
  }
  return text.toString();
}
