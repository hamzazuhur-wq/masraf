/// Providers للحالة — المصادقة + الجلسة
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_l10n.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/remote/supabase_client.dart';

/// المستخدم الحالي (null = غير مسجّل)
final authStateProvider = StreamProvider<AuthState>((ref) {
  return auth.onAuthStateChange;
});

/// هل المستخدم مسجّل دخول؟
final isSignedInProvider = Provider<bool>((ref) {
  // currentSession is restored synchronously by Supabase on app startup.
  // Watching the stream alone can briefly return false while it is loading,
  // which makes go_router redirect a valid saved session to /login.
  ref.watch(authStateProvider);
  return auth.currentSession != null;
});

/// معرّف المستخدم الحالي
final currentUserIdProvider = Provider<String?>((ref) {
  return auth.currentUser?.id;
});

/// بريد المستخدم
final currentUserEmailProvider = Provider<String?>((ref) {
  return auth.currentUser?.email;
});

/// الاسم الظاهر من metadata، مع fallback لا يكشف معلومات إضافية.
final currentUserNameProvider = Provider<String>((ref) {
  // مراقبة تغيّر حالة المصادقة لإعادة البناء بعد updateUser
  ref.watch(authStateProvider);
  final metadata = auth.currentUser?.userMetadata ?? const <String, dynamic>{};
  return (metadata['display_name'] ?? metadata['full_name'] ?? trFor('ar','auto_124'))
      as String;
});