import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../shared/presentation/widgets/shelly_backdrop.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ShellyBackdrop(child: shell),
      bottomNavigationBar: NavigationBar(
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
    );
  }
}
