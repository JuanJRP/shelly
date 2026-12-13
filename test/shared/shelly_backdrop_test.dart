import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/shared/presentation/theme/shelly_colors.dart';
import 'package:shelly/shared/presentation/widgets/shelly_backdrop.dart';

void main() {
  testWidgets('paints an opaque background so the lock screen hides the app behind it', (tester) async {
    await tester.pumpWidget(const ShellyBackdrop(child: SizedBox()));

    final fill = tester.widget<ColoredBox>(
      find.descendant(of: find.byType(ShellyBackdrop), matching: find.byType(ColoredBox)),
    );
    expect(fill.color, ShellyColors.bg);
    expect(fill.color.a, 1);
  });
}
