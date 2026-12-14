import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/files/presentation/views/file_browser_screen.dart';
import '../features/files/presentation/views/files_view.dart';
import '../features/hosts/presentation/views/host_edit_view.dart';
import '../features/hosts/presentation/views/hosts_view.dart';
import '../features/keys/presentation/views/identity_edit_view.dart';
import '../features/keys/presentation/views/import_key_view.dart';
import '../features/keys/presentation/views/keys_view.dart';
import '../features/security/presentation/views/pin_setup_view.dart';
import '../features/settings/presentation/views/settings_view.dart';
import '../features/sync/presentation/views/sync_view.dart';
import '../features/snippets/presentation/views/snippets_view.dart';
import '../features/terminal/presentation/views/key_bar_settings_view.dart';
import '../features/terminal/presentation/views/session_logs_view.dart';
import '../features/terminal/presentation/views/sessions_view.dart';
import '../features/terminal/presentation/views/terminal_workspace.dart';
import 'home_shell.dart';
import '../core/i18n.dart';

GoRouter createRouter() {
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/hosts',
    routes: [
      GoRoute(
        path: '/terminal/:id',
        parentNavigatorKey: rootKey,
        builder: (_, state) => TerminalWorkspace(sessionId: state.pathParameters['id']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/hosts',
                builder: (_, _) => const HostsView(),
                routes: [
                  GoRoute(path: 'new', parentNavigatorKey: rootKey, builder: (_, _) => const HostEditView()),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootKey,
                    builder: (_, state) => HostEditView(hostId: state.pathParameters['id']),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/sessions', builder: (_, _) => const SessionsView())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/files',
                builder: (_, _) => const FilesView(),
                routes: [
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootKey,
                    builder: (_, state) => FileBrowserScreen(
                      hostId: state.pathParameters['id']!,
                      startPath: state.uri.queryParameters['path'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/keys',
                builder: (_, _) => const KeysView(),
                routes: [
                  GoRoute(path: 'import', parentNavigatorKey: rootKey, builder: (_, _) => const ImportKeyView()),
                  GoRoute(
                    path: 'identities/new',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const IdentityEditView(),
                  ),
                  GoRoute(
                    path: 'identities/:id',
                    parentNavigatorKey: rootKey,
                    builder: (_, state) => IdentityEditView(identityId: state.pathParameters['id']),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, _) => const SettingsView(),
                routes: [
                  GoRoute(path: 'sync', parentNavigatorKey: rootKey, builder: (_, _) => const SyncView()),
                  GoRoute(
                    path: 'snippets',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => SnippetsView(back: tr('Ajustes')),
                  ),
                  GoRoute(path: 'keys', parentNavigatorKey: rootKey, builder: (_, _) => const KeyBarSettingsView()),
                  GoRoute(path: 'logs', parentNavigatorKey: rootKey, builder: (_, _) => const SessionLogsView()),
                  GoRoute(
                    path: 'pin',
                    parentNavigatorKey: rootKey,
                    builder: (context, _) => PinSetupView(requireCurrent: true, onDone: () => Navigator.pop(context)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
