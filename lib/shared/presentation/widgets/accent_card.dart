import 'package:flutter/material.dart';

class AccentCard extends StatelessWidget {
  const AccentCard({super.key, required this.child, required this.onTap, this.radius = 16});

  final Widget child;
  final VoidCallback onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFF3A3121)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0, 0.7],
          colors: [Color(0xFF2A2318), Color(0xFF1D2026)],
        ),
        boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 20, offset: Offset(0, 8))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: BorderRadius.circular(radius), onTap: onTap, child: child),
      ),
    );
  }
}
