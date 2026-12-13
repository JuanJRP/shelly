import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/terminal/presentation/views/terminal_workspace.dart';

void main() {
  const split = (primary: 'a', secondary: 'b');

  test('switching a pane to another session leaves the other pane alone', () {
    expect(switchPane(split, primary: true, id: 'c'), (primary: 'c', secondary: 'b'));
    expect(switchPane(split, primary: false, id: 'c'), (primary: 'a', secondary: 'c'));
    expect(switchPane((primary: 'a', secondary: null), primary: true, id: 'c'), (primary: 'c', secondary: null));
  });

  test('switching to the session in the other pane swaps the two', () {
    expect(switchPane(split, primary: true, id: 'b'), (primary: 'b', secondary: 'a'));
    expect(switchPane(split, primary: false, id: 'a'), (primary: 'b', secondary: 'a'));
  });

  test('closing a pane leaves the other one alone', () {
    expect(closePane(split, primary: true), (primary: 'b', secondary: null));
    expect(closePane(split, primary: false), (primary: 'a', secondary: null));
  });
}
