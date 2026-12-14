import 'i18n_en.dart';

enum Language { spanish, english }

var _language = Language.spanish;

Language get currentLanguage => _language;

set currentLanguage(Language value) => _language = value;

/// Spanish is the source text and the lookup key; `{0}`, `{1}`... take [args] in order.
String tr(String spanish, [List<Object?> args = const []]) {
  var text = _language == Language.english ? englishText[spanish] ?? spanish : spanish;
  for (var i = 0; i < args.length; i++) {
    text = text.replaceAll('{$i}', '${args[i]}');
  }
  return text;
}
