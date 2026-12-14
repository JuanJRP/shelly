import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/i18n.dart';
import 'package:shelly/core/i18n_en.dart';

final _call = RegExp(r"\btr\(\s*((?:'(?:[^'\\]|\\.)*'\s*)+)");
final _part = RegExp(r"'((?:[^'\\]|\\.)*)'");
final _placeholder = RegExp(r'\{\d+\}');

String _unescape(String source) => source.replaceAllMapped(RegExp(r'\\(.)'), (m) => m[1]!);

Set<String> _placeholders(String text) => {for (final m in _placeholder.allMatches(text)) m[0]!};

void main() {
  tearDown(() => currentLanguage = Language.spanish);

  test('every text in the app has an English translation with the same placeholders', () {
    final missing = <String>[];
    final files = Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      for (final call in _call.allMatches(file.readAsStringSync())) {
        final key = _unescape(_part.allMatches(call[1]!).map((m) => m[1]).join());
        final english = englishText[key];
        if (english == null || !_placeholders(english).containsAll(_placeholders(key))) {
          missing.add('${file.path}: $key');
        }
      }
    }
    expect(missing, isEmpty);
  });

  test('tr fills placeholders in the current language and falls back to Spanish', () {
    expect(tr('Subiendo {0} de {1}: {2}', [1, 3, 'a.txt']), 'Subiendo 1 de 3: a.txt');

    currentLanguage = Language.english;
    expect(tr('Subiendo {0} de {1}: {2}', [1, 3, 'a.txt']), 'Uploading 1 of 3: a.txt');
    expect(tr('Texto sin traducir'), 'Texto sin traducir');
  });
}
