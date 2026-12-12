import 'package:flutter/material.dart';

import '../features/security/presentation/widgets/app_lock_gate.dart';
import 'router.dart';
import 'theme.dart';

class ShellyApp extends StatefulWidget {
  const ShellyApp({super.key});

  @override
  State<ShellyApp> createState() => _ShellyAppState();
}

class _ShellyAppState extends State<ShellyApp> {
  final _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Shelly',
      theme: shellyTheme,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      builder: (_, child) => AppLockGate(child: child!),
    );
  }
}
