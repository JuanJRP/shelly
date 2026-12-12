import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/security/presentation/widgets/app_lock_gate.dart';
import '../features/sync/application/sync_providers.dart';
import '../features/terminal/application/open_sessions.dart';
import '../features/terminal/presentation/view_models/terminal_view_model.dart';
import 'router.dart';
import 'theme.dart';

class ShellyApp extends ConsumerStatefulWidget {
  const ShellyApp({super.key});

  @override
  ConsumerState<ShellyApp> createState() => _ShellyAppState();
}

class _ShellyAppState extends ConsumerState<ShellyApp> {
  final _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the sync controller alive so it syncs on unlock and when the app goes to the background.
    ref.listen(syncControllerProvider, (_, _) {});
    // Sessions opened to run a snippet on several hosts connect right away, without being shown.
    ref.listen(openSessionsProvider, (previous, next) {
      final known = {...?previous?.map((s) => s.id)};
      for (final session in next) {
        if (session.background && !known.contains(session.id)) {
          ref.read(terminalViewModelProvider(session.id).notifier).start();
        }
      }
    });
    return MaterialApp.router(
      title: 'Shelly',
      theme: shellyTheme,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      builder: (_, child) => AppLockGate(child: child!),
    );
  }
}
