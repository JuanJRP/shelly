import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/presentation/theme/shelly_colors.dart';
import '../../application/security_providers.dart';
import '../views/lock_screen.dart';
import '../views/pin_setup_view.dart';

/// Sits above the navigator so open screens and SSH sessions stay alive under the lock.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = ref.read(appLockProvider.notifier);
    switch (state) {
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        lock.backgrounded();
      case AppLifecycleState.resumed:
        lock.foregrounded();
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(appLockProvider);
    final locked = status != LockStatus.unlocked;
    return Listener(
      onPointerDown: (_) => ref.read(appLockProvider.notifier).userActivity(),
      child: Stack(
        children: [
          ExcludeFocus(excluding: locked, child: widget.child),
          if (locked)
            Positioned.fill(
              child: switch (status) {
                LockStatus.needsSetup => PinSetupView(onDone: ref.read(appLockProvider.notifier).unlock),
                LockStatus.locked => const LockScreen(),
                _ => const ColoredBox(color: ShellyColors.bg),
              },
            ),
        ],
      ),
    );
  }
}
