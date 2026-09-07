import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import 'state/providers/workspace_providers.dart';
import 'state/providers/pending_quick_add_provider.dart';

import 'core/l10n/locale_provider.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'data/remote/supabase_client.dart';
import 'state/providers/theme_providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initSupabase();
  final container = ProviderContainer();
  await loadSelectedWorkspace(container);
  // persist on change
  container.listen<String?>(selectedWorkspaceIdProvider, (_, next) {
    persistSelectedWorkspace(next);
  });
  _handleIncomingLinks(container);
  runApp(UncontrolledProviderScope(container: container, child: const BaytnaApp()));
}

/// يلتقط رابط الرجوع من Supabase OAuth (PKCE) ويحوّل الكود لجلسة فعليّة.
/// مهم لـ Google Sign-In: Chrome Custom Tab يفتح الرابط، يرجع لتطبيقنا،
/// والـ PKCE يحتاج exchangeCodeForSession قبل ما يصير عندنا session.
void _handleIncomingLinks(ProviderContainer container) {
  final appLinks = AppLinks();
  // لو التطبيق انفتح من رابط (cold start) — نستنى لحد ما يصير router تهيئة
  Future<void>(() async {
    try {
      final uri = await appLinks.getInitialLink();
      if (uri != null) {
        debugPrint('Initial deep link: $uri');
        await _exchangeIfPossible(uri, container);
      }
    } catch (e) {
      debugPrint('getInitialLink error: $e');
    }
  });
  // لو التطبيق شغال (warm start)
  appLinks.uriLinkStream.listen((uri) async {
    debugPrint('Incoming deep link: $uri');
    await _exchangeIfPossible(uri, container);
  }, onError: (e) => debugPrint('app_links error: $e'));
}

/// يحوّل code → session لو الـ URL يحتوي على code (PKCE flow).
/// للـ OTP magic link لا يحتاج هذا — Supabase يلتقطه تلقائياً من onAuthStateChange.
/// كذلك يلتقط `io.baytna.app://add-tx` لتفعيل Quick Add Widget.
Future<void> _exchangeIfPossible(Uri uri, ProviderContainer container) async {
  try {
    if (uri.scheme == 'io.baytna.app' && uri.host == 'add-tx') {
      container.read(pendingQuickAddProvider.notifier).state = true;
      return;
    }
    final code = uri.queryParameters['code'];
    if (code != null && code.isNotEmpty) {
      await auth.exchangeCodeForSession(code);
    }
  } catch (e) {
    debugPrint('exchangeCodeForSession failed: $e');
  }
}

/// Phase 3 — إشارة quick-add من deep link قبل runApp.
bool _pendingQuickAddFromDeepLink = false;

/// يستدعيها main.dart بعد تهيئة الـ container لاستهلاك الإشارة.
bool consumePendingQuickAddFromDeepLink() {
  if (!_pendingQuickAddFromDeepLink) return false;
  _pendingQuickAddFromDeepLink = false;
  return true;
}

class BaytnaApp extends ConsumerWidget {
  const BaytnaApp({super.key});

  @override
  Widget build(BuildContext ctx, WidgetRef ref) {
    final router = AppRouter.create(ref);
    final locale = ref.watch(localeProvider);
    final isArabic = locale.languageCode == 'ar';
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      localizationsDelegates: const [
        GlobalWidgetsLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar'), Locale('en')],
      locale: locale,
      builder: (context, child) => Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      routerConfig: router,
    );
  }
}