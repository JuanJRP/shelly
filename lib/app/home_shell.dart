import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../shared/presentation/theme/shelly_colors.dart';
import '../shared/presentation/widgets/shelly_backdrop.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ShellyBackdrop(child: shell),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: ShellyColors.border),
              boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 20, offset: Offset(0, 8))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: NavigationBar(
                height: 64,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                selectedIndex: shell.currentIndex,
                onDestinationSelected: (index) => shell.goBranch(index, initialLocation: index == shell.currentIndex),
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.dns_outlined), label: 'Hosts'),
                  NavigationDestination(icon: Icon(Icons.key_outlined), label: 'Claves'),
                  NavigationDestination(icon: Icon(Icons.code), label: 'Snippets'),
                  NavigationDestination(icon: Icon(Icons.folder_outlined), label: 'Archivos'),
                  NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Ajustes'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
