import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/domain/command_history.dart';

void main() {
  test('follows the typed line through backspaces and Enter', () {
    final line = CommandLine();
    expect(line.input('git stx'), isNull);
    line.input('\x7fatus');
    expect(line.text, 'git status');
    expect(line.input('\r'), 'git status');
    expect(line.text, '');
  });

  test('an arrow or Ctrl+R makes the line unknown until the next Enter, Ctrl+C clears it', () {
    final line = CommandLine()..input('ls\x1b[A');
    expect(line.text, isNull);
    expect(line.input('\r'), isNull);
    line.input('rm -rf\x03');
    expect(line.text, '');
    line.input('\x12');
    expect(line.text, isNull);
  });

  test('remembers newest first without repeats and suggests history before snippets', () {
    final history = remember(remember(remember([], 'ls -la'), 'git pull'), 'ls -la');
    expect(history, ['ls -la', 'git pull']);
    expect(remember(history, '   '), history);

    expect(suggestCommands('g', history, ['git log --oneline', 'git pull']), ['git pull', 'git log --oneline']);
    expect(suggestCommands('git pull', history, const []), isEmpty);
    expect(suggestCommands(' ', history, const []), isEmpty);
  });
}
