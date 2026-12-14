import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n.dart';
import '../features/security/application/security_providers.dart';
import '../features/settings/application/language_providers.dart';
import '../features/settings/domain/app_language.dart';
import '../features/security/presentation/widgets/app_lock_gate.dart';
import '../features/sync/application/sync_providers.dart';
import '../features/terminal/application/open_sessions.dart';
import '../features/terminal/presentation/view_models/terminal_view_model.dart';
import '../features/updates/application/updates_providers.dart';
import '../shared/presentation/widgets/update_dialog.dart';
import 'router.dart';
import 'theme.dart';
import '../shared/presentation/widgets/shelly_backdrop.dart';

class ShellyApp extends ConsumerStatefulWidget {
  const ShellyApp({super.key});

  @override
  ConsumerState<ShellyApp> createState() => _ShellyAppState();
}

class _ShellyAppState extends ConsumerState<ShellyApp> {
  final _router = createRouter();
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  var _checkedForUpdate = false;

  @override
  void initState() {
    super.initState();
    // After unlocking, so the notice is not hidden behind the lock screen.
    ref.listenManual(appLockProvider, fireImmediately: true, (_, status) async {
      if (status != LockStatus.unlocked || _checkedForUpdate) return;
      _checkedForUpdate = true;
      final release = await ref.read(updatesProvider.notifier).checkIfDue();
      final context = _router.routerDelegate.navigatorKey.currentContext;
      if (release != null && context != null && context.mounted) await showUpdateDialog(context, release);
    });
  }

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
    final language = resolveLanguage(
      ref.watch(appLanguageProvider),
      WidgetsBinding.instance.platformDispatcher.locale.languageCode,
    );
    if (language != currentLanguage) {
      currentLanguage = language;
      // Texts are looked up while building, so every widget builds again, const ones included.
      WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll(context as Element));
    }
    return MaterialApp.router(
      title: 'Shelly',
      locale: Locale(language == Language.english ? 'en' : 'es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: shellyTheme,
      routerConfig: _router,
      scaffoldMessengerKey: _messenger,
      debugShowCheckedModeBanner: false,
      builder: (_, child) => ShellyBackdrop(child: AppLockGate(child: child!)),
    );
  }
}

void _rebuildAll(Element element) {
  element
    ..markNeedsBuild()
    ..visitChildren(_rebuildAll);
}
