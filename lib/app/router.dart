import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/features/document/presentation/bookmarks_screen.dart';
import 'package:verengai/features/document/presentation/document_details_screen.dart';
import 'package:verengai/features/document/presentation/highlights_screen.dart';
import 'package:verengai/features/document/presentation/notes_screen.dart';
import 'package:verengai/features/home/presentation/home_screen.dart';
import 'package:verengai/features/library/presentation/folder_screen.dart';
import 'package:verengai/features/library/presentation/library_screen.dart';
import 'package:verengai/features/library/presentation/library_search_screen.dart';
import 'package:verengai/features/reader/presentation/reader_screen.dart';
import 'package:verengai/features/settings/presentation/about_screen.dart';
import 'package:verengai/features/settings/presentation/settings_screen.dart';
import 'package:verengai/features/statistics/presentation/history_screen.dart';
import 'package:verengai/features/statistics/presentation/statistics_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// The route table.
///
/// Home, Library and Settings live inside a shell so the bottom bar persists and each tab keeps its
/// own navigation stack. Everything else sits outside it: the reader in particular fills the screen
/// and must not have a navigation bar competing with the page, and it is always pushed so that back
/// returns the user to wherever they opened it from.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    // Lets Android restore the user's place after the process is killed in the background.
    restorationScopeId: 'verengai',
    // Somewhere to land rather than a developer error page. A location that matches nothing is a
    // navigation mistake to recover from, not a screen worth rendering.
    onException: (context, state, router) => router.go('/home'),
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => _HomeShell(shell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                builder: (context, state) => const LibraryScreen(),
                routes: [
                  GoRoute(
                    path: 'folder/:folderId',
                    builder: (context, state) => FolderScreen(
                      folderId: int.parse(state.pathParameters['folderId']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'about',
                    builder: (context, state) => const AboutScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/reader/:documentId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ReaderScreen(
          documentId: int.parse(state.pathParameters['documentId']!),
          initialPage: int.tryParse(state.uri.queryParameters['page'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/document/:documentId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => DocumentDetailsScreen(
          documentId: int.parse(state.pathParameters['documentId']!),
        ),
        routes: [
          GoRoute(
            path: 'bookmarks',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (context, state) => BookmarksScreen(
              documentId: int.parse(state.pathParameters['documentId']!),
            ),
          ),
          GoRoute(
            path: 'notes',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (context, state) => NotesScreen(
              documentId: int.parse(state.pathParameters['documentId']!),
            ),
          ),
          GoRoute(
            path: 'highlights',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (context, state) => HighlightsScreen(
              documentId: int.parse(state.pathParameters['documentId']!),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/statistics',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const StatisticsScreen(),
      ),
      GoRoute(
        path: '/history',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/search',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LibrarySearchScreen(),
      ),
    ],
  );
});

class _HomeShell extends StatelessWidget {
  const _HomeShell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        // `initialLocation` on a re-tap returns the branch to its root, which is what users expect
        // from tapping the tab they are already on.
        onDestinationSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.collections_bookmark_outlined),
            selectedIcon: Icon(Icons.collections_bookmark),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
