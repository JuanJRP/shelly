import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/security/presentation/widgets/app_lock_gate.dart';
import '../features/sync/application/sync_providers.dart';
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
    return MaterialApp.router(
      title: 'Shelly',
      theme: shellyTheme,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      builder: (_, child) => AppLockGate(child: child!),
    );
  }
}
