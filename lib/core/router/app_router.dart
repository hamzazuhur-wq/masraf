/// توجيه التطبيق — go_router + Shell مع nav ٤ + حركات اتجاهية
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../widgets/app_nav_bar.dart';
import '../../state/providers/auth_providers.dart';
import '../../state/providers/workspace_providers.dart';
import '../../features/auth/login_screen.dart';
import '../../features/workspaces/workspaces_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/transactions/operations_screen.dart';
import '../../features/analytics/analytics_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settings/profile_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/reports/report_screen.dart';

/// Tab route index mapping (for direction detection)
const _tabPaths = ['/', '/operations', '/analytics', '/settings'];

int _tabIndex(String path) {
  final idx = _tabPaths.indexOf(path);
  return idx < 0 ? 0 : idx;
}

/// Direction-aware page transition for sibling tab navigation.
/// Slides from right if navigating forward, left if backward.
Page<void> _motionPage(
  GoRouterState state,
  Widget child, {
  String? previousPath,
}) {
  final currentIdx = _tabIndex(state.matchedLocation);
  final prevIdx = _tabIndex(previousPath ?? '/');
  final goingRight = currentIdx > prevIdx;

  // Direction offset: entering page comes from right or left
  final slideOffset = goingRight ? const Offset(0.06, 0) : const Offset(-0.06, 0);

  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      // Slide + subtle fade — lightweight, direction-aware
      return SlideTransition(
        position: Tween<Offset>(
          begin: slideOffset,
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.6, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Non-tab pages get a simple fade transition
Page<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 160),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(opacity: curved, child: child);
    },
  );
}

class AppRouter {
  static GoRouter create(WidgetRef ref) {
    // Track previous path for direction-aware transitions
    String previousPath = '/';

    return GoRouter(
      initialLocation: '/',
      redirect: (ctx, state) {
        final signedIn = ref.read(isSignedInProvider);
        final loc = state.matchedLocation;

        if (!signedIn && loc != '/login') return '/login';

        if (signedIn && loc == '/login') {
          final wsId = ref.read(selectedWorkspaceIdProvider);
          return wsId == null ? '/workspaces' : '/';
        }

        return null;
      },
      onNavWithResult: (prev, next) {
        previousPath = prev.matchedLocation;
      },
      refreshListenable: GoRouterRefreshListenable(ref),
      routes: [
        ShellRoute(
          builder: (ctx, state, child) {
            final loc = state.matchedLocation;
            final idx = _tabIndex(loc);
            // Back behavior
            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, _) {
                if (didPop) return;
                if (loc == '/' || loc == '/login') {
                  SystemNavigator.pop();
                } else if (idx > 0) {
                  ctx.go('/');
                }
              },
              child: Scaffold(
                body: child,
                bottomNavigationBar: AppNavBar(
                  currentIndex: idx,
                  onTap: (i) {
                    final target = _tabPaths[i];
                    if (loc != target) ctx.go(target);
                  },
                ),
              ),
            );
          },
          routes: [
            GoRoute(
              path: '/',
              pageBuilder: (c, s) => _motionPage(s, HomeScreen(), previousPath: previousPath),
            ),
            GoRoute(
              path: '/operations',
              pageBuilder: (c, s) => _motionPage(s, OperationsScreen(), previousPath: previousPath),
            ),
            GoRoute(
              path: '/analytics',
              pageBuilder: (c, s) => _motionPage(s, AnalyticsScreen(), previousPath: previousPath),
            ),
            GoRoute(
              path: '/settings',
              pageBuilder: (c, s) => _motionPage(s, SettingsScreen(), previousPath: previousPath),
            ),
          ],
        ),
        GoRoute(path: '/login', builder: (c, s) => _fadePage(s, LoginScreen())),
        GoRoute(path: '/workspaces', builder: (c, s) => _fadePage(s, WorkspacesScreen())),
        GoRoute(path: '/profile', builder: (c, s) => _fadePage(s, ProfileScreen())),
        GoRoute(path: '/notifications', builder: (c, s) => _fadePage(s, NotificationsScreen())),
        GoRoute(
          path: '/report/:period',
          builder: (c, s) => _fadePage(
            s,
            ReportScreen(period: s.pathParameters['period'] ?? 'weekly'),
          ),
        ),
      ],
    );
  }
}

class GoRouterRefreshListenable extends ChangeNotifier {
  GoRouterRefreshListenable(WidgetRef ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
    ref.listen(selectedWorkspaceIdProvider, (_, __) => notifyListeners());
  }
}
