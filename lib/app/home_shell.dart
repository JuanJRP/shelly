import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/terminal/application/open_sessions.dart';

import '../shared/presentation/theme/shelly_colors.dart';
import '../shared/presentation/widgets/shelly_backdrop.dart';
import '../core/i18n.dart';

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(openSessionsProvider).length;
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
                destinations: [
                  NavigationDestination(icon: Icon(Icons.dns_outlined), label: tr('Hosts')),
                  NavigationDestination(
                    icon: Badge(
                      isLabelVisible: sessions > 0,
                      label: Text('$sessions'),
                      child: const Icon(Icons.terminal),
                    ),
                    label: tr('Sesiones'),
                  ),
                  NavigationDestination(icon: Icon(Icons.folder_outlined), label: tr('Archivos')),
                  NavigationDestination(icon: Icon(Icons.key_outlined), label: tr('Claves')),
                  NavigationDestination(icon: Icon(Icons.settings_outlined), label: tr('Ajustes')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
