import 'package:flutter/material.dart';

import '../theme/shelly_text.dart';

class ScreenPage extends StatelessWidget {
  const ScreenPage({super.key, required this.title, this.child});

  final String title;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(title, style: ShellyText.display),
            const SizedBox(height: 16),
            if (child case final child?) Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
