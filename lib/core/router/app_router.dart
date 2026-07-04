import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketvault/features/auth/data/auth_repository.dart';
import 'package:pocketvault/features/auth/presentation/auth_gate.dart';
import 'package:pocketvault/features/auth/presentation/lock_screen.dart';
import 'package:pocketvault/features/auth/presentation/pin_setup_screen.dart';
import 'package:pocketvault/features/backup/presentation/backup_screen.dart';
import 'package:pocketvault/features/dashboard/presentation/dashboard_screen.dart';
import 'package:pocketvault/features/document/data/document.dart';
import 'package:pocketvault/features/document/presentation/add_document_screen.dart';
import 'package:pocketvault/features/document/presentation/document_detail_screen.dart';
import 'package:pocketvault/features/document/presentation/document_list_screen.dart';
import 'package:pocketvault/features/document/presentation/document_viewer_screen.dart';
import 'package:pocketvault/features/scanner/presentation/scanner_screen.dart';
import 'package:pocketvault/features/search/presentation/search_screen.dart';
import 'package:pocketvault/features/settings/presentation/settings_screen.dart';
import 'package:pocketvault/features/trash/presentation/trash_screen.dart';

final navigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = ValueNotifier<bool>(false);

  ref.listen<bool>(appLockedProvider, (_, locked) {
    authNotifier.value = locked;
  });

  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/auth',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final locked = ref.read(appLockedProvider);
      final onAuth = state.matchedLocation == '/auth' ||
          state.matchedLocation == '/lock' ||
          state.matchedLocation == '/pin-setup';
      if (locked && !onAuth) return '/lock';
      return null;
    },
    routes: [
      GoRoute(
        path: '/auth',
        builder: (ctx, _) => const AuthGate(),
      ),
      GoRoute(
        path: '/lock',
        builder: (ctx, _) => const LockScreen(),
      ),
      GoRoute(
        path: '/pin-setup',
        builder: (ctx, _) => const PinSetupScreen(),
      ),
      ShellRoute(
        builder: (ctx, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (ctx, _) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/documents',
            builder: (ctx, state) {
              final category = state.uri.queryParameters['category'];
              return DocumentListScreen(initialCategory: category);
            },
          ),
          GoRoute(
            path: '/scanner',
            builder: (ctx, _) => const ScannerScreen(),
          ),
          GoRoute(
            path: '/search',
            builder: (ctx, _) => const SearchScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (ctx, _) => const SettingsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/document/:id',
        builder: (ctx, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return DocumentDetailScreen(documentId: id);
        },
      ),
      GoRoute(
        path: '/document/:id/view',
        builder: (ctx, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          final doc = state.extra as Document?;
          return DocumentViewerScreen(documentId: id, document: doc);
        },
      ),
      GoRoute(
        path: '/add-document',
        builder: (ctx, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return AddDocumentScreen(
            initialFilePath: extra?['filePath'] as String?,
            initialCategory: extra?['category'] as DocumentCategory?,
          );
        },
      ),
      GoRoute(
        path: '/trash',
        builder: (ctx, _) => const TrashScreen(),
      ),
      GoRoute(
        path: '/backup',
        builder: (ctx, _) => const BackupScreen(),
      ),
    ],
  );
});

class MainShell extends ConsumerStatefulWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _selectedIndex = 0;

  static const _tabs = [
    (path: '/dashboard', icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Home'),
    (path: '/documents', icon: Icons.folder_outlined, activeIcon: Icons.folder, label: 'Documents'),
    (path: '/scanner', icon: Icons.document_scanner_outlined, activeIcon: Icons.document_scanner, label: 'Scan'),
    (path: '/search', icon: Icons.search_outlined, activeIcon: Icons.search, label: 'Search'),
    (path: '/settings', icon: Icons.settings_outlined, activeIcon: Icons.settings, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1D26) : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark
                  ? const Color(0xFF2A2D38)
                  : const Color(0xFFE8ECF4),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_tabs.length, (i) {
                final tab = _tabs[i];
                final selected = _selectedIndex == i;
                return Expanded(
                  child: _NavItem(
                    icon: tab.icon,
                    activeIcon: tab.activeIcon,
                    label: tab.label,
                    selected: selected,
                    onTap: () {
                      setState(() => _selectedIndex = i);
                      context.go(tab.path);
                    },
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurface.withOpacity(0.5);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? scheme.primary.withOpacity(0.12) : null,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              selected ? activeIcon : icon,
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
