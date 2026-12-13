import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/domain/search.dart';

void main() {
  test('finds every match, ignoring case', () {
    expect(findMatches(['Error: disk full', 'ok', 'error error'], 'ERROR'), [
      (row: 0, column: 0, length: 5),
      (row: 2, column: 0, length: 5),
      (row: 2, column: 6, length: 5),
    ]);
    expect(findMatches(['abc'], ''), isEmpty);
  });
}
