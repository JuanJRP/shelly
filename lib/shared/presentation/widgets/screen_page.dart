import 'package:flutter/material.dart';

import '../theme/shelly_text.dart';

class ScreenPage extends StatelessWidget {
  const ScreenPage({super.key, required this.title, this.action, this.child});

  final String title;
  final Widget? action;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
            child: Row(
              children: [
                Expanded(child: Text(title, style: ShellyText.display)),
                ?action,
              ],
            ),
          ),
          if (child case final child?) Expanded(child: child),
        ],
      ),
    );
  }
}
