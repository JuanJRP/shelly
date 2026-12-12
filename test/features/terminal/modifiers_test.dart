import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/domain/modifiers.dart';

void main() {
  test('ctrl turns letters and symbols into control codes', () {
    expect(applyModifiers('c', ctrl: true, alt: false), '\x03');
    expect(applyModifiers('C', ctrl: true, alt: false), '\x03');
    expect(applyModifiers('[', ctrl: true, alt: false), '\x1b');
    expect(applyModifiers('1', ctrl: true, alt: false), '1');
  });

  test('alt prefixes escape and pastes pass through', () {
    expect(applyModifiers('b', ctrl: false, alt: true), '\x1bb');
    expect(applyModifiers('x', ctrl: true, alt: true), '\x1b\x18');
    expect(applyModifiers('ls -la', ctrl: true, alt: false), 'ls -la');
  });
}
