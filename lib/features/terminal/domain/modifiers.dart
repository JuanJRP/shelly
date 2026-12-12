const _ctrlSymbols = {'@': 0, ' ': 0, '[': 27, r'\': 28, ']': 29, '^': 30, '_': 31, '?': 127};

/// What a single typed character becomes with the on-screen Ctrl/Alt held, as a real keyboard sends it:
/// Ctrl maps letters and a few symbols to control codes, Alt prefixes ESC. Longer input (pastes, escape
/// sequences from special keys) passes through untouched.
String applyModifiers(String input, {required bool ctrl, required bool alt}) {
  if ((!ctrl && !alt) || input.runes.length != 1) return input;
  var output = input;
  if (ctrl) {
    final code = input.codeUnitAt(0);
    final lower = code | 0x20;
    if (lower >= 0x61 && lower <= 0x7a) {
      output = String.fromCharCode(lower & 0x1f);
    } else if (_ctrlSymbols[input] case final control?) {
      output = String.fromCharCode(control);
    }
  }
  return alt ? '\x1b$output' : output;
}
