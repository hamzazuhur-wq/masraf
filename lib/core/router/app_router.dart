/// توجيه التطبيق — go_router + Shell مع nav ٤
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../widgets/app_nav_bar.dart';
import '../motion/motion_theme.dart';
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

Page<void> _motionPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: MotionTheme.pageTransitionDuration,
    reverseTransitionDuration: MotionTheme.pageReverseDuration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: MotionTheme.pageSpringCurve(),
        reverseCurve: MotionTheme.pageSpringCurve().flipped,
      );
      // اتجاه LTR/RTL حسب لغة التطبيق
      final isRtl = Directionality.of(context) == TextDirection.rtl;
      final slideBegin = Offset(isRtl ? -0.05 : 0.05, 0.0);
      return SlideTransition(
        position: Tween<Offset>(
          begin: slideBegin,
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class AppRouter {
  static GoRouter create(WidgetRef ref) {
    return GoRouter(
      // نقطة البداية — بتُحدّث تلقائياً عبر الـ redirect أدناه
      initialLocation: '/',
      redirect: (ctx, state) {
        final signedIn = ref.read(isSignedInProvider);
        final loc = state.matchedLocation;

        // غير مسجّل → دائماً login
        if (!signedIn && loc != '/login') return '/login';

        // مسجّل لكن بـ login → حدد الوجه
        if (signedIn && loc == '/login') {
          final wsId = ref.read(selectedWorkspaceIdProvider);
          // ما عنده مساحة محفوظة → روح لاختيار المساحة
          return wsId == null ? '/workspaces' : '/';
        }

        return null;
      },
      refreshListenable: GoRouterRefreshListenable(ref),
      routes: [
        ShellRoute(
          builder: (ctx, state, child) {
            final loc = state.matchedLocation;
            final idx = switch (loc) {
              '/operations' => 1,
              '/analytics' => 2,
              '/settings' => 3,
              _ => 0,
            };
            // سلوك Back:
            // - لو أنا على تاب غير الرئيسية → ارجع للرئيسية
            // - لو أنا على الرئيسية + الجلسة فارغة → اسمح بالخروج
            // - غير هيك (sub-pages) → اترك للـ Navigator الافتراضي
            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, _) {
                if (didPop) return;
                if (loc == '/' || loc == '/login') {
                  // على الرئيسية أو login: اطلع من التطبيق
                  SystemNavigator.pop();
                } else if (idx > 0) {
                  // على تاب آخر: ارجع للرئيسية
                  ctx.go('/');
                }
                // sub-pages (profile, workspaces, notifications): الافتراضي يتولاها
              },
              child: Scaffold(
                body: child,
                bottomNavigationBar: AppNavBar(
                  currentIndex: idx,
                  onTap: (i) {
                    final target = switch (i) {
                      1 => '/operations',
                      2 => '/analytics',
                      3 => '/settings',
                      _ => '/',
                    };
                    if (loc != target) ctx.go(target);
                  },
                ),
              ),
            );
          },
          routes: [
            GoRoute(
              path: '/',
              pageBuilder: (c, s) => _motionPage(s, HomeScreen()),
            ),
            GoRoute(
              path: '/operations',
              pageBuilder: (c, s) => _motionPage(s, OperationsScreen()),
            ),
            GoRoute(
              path: '/analytics',
              pageBuilder: (c, s) => _motionPage(s, AnalyticsScreen()),
            ),
            GoRoute(
              path: '/settings',
              pageBuilder: (c, s) => _motionPage(s, SettingsScreen()),
            ),
          ],
        ),
        // شاشات خارج الـ shell
        GoRoute(path: '/login', builder: (c, s) => LoginScreen()),
        GoRoute(
          path: '/workspaces',
          builder: (c, s) => WorkspacesScreen(),
        ),
        GoRoute(path: '/profile', builder: (c, s) => ProfileScreen()),
        GoRoute(
          path: '/notifications',
          builder: (c, s) => NotificationsScreen(),
        ),
        GoRoute(
          path: '/report/:period',
          builder: (c, s) =>
              ReportScreen(period: s.pathParameters['period'] ?? 'weekly'),
        ),
      ],
    );
  }
}

/// يحوّل تغيّر Riverpod لـ Listenable لـ go_router.
class GoRouterRefreshListenable extends ChangeNotifier {
  GoRouterRefreshListenable(WidgetRef ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
    ref.listen(selectedWorkspaceIdProvider, (_, __) => notifyListeners());
  }
}