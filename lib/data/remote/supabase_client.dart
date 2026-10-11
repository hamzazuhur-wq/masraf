import 'dart:io';

import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// يقرأ مفاتيح Supabase من ملف .env.keys (مرفق assets + ممكن من نظام الملفات)
/// القيم النهائية: --dart-define يغلب (لأغراض الديبلويمنت المحترف)،
/// وإلا نقرأ من ملف .env.keys المرفق في assets أو في جذر المشروع.
Future<({String url, String key})> _loadKeys() async {
  // 1) dart-define أولاً (حالة البناء المهنية)
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_ANON');
  if (url.isNotEmpty && key.isNotEmpty) return (url: url, key: key);

  // 2) dart-define publishable key (المستخدم في build_masraf_release.sh)
  const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (url.isNotEmpty && publishableKey.isNotEmpty) return (url: url, key: publishableKey);

  // 3) من assets/.env.keys (المرفق مع التطبيق وقت البناء)
  try {
    final raw = await rootBundle.loadString('.env.keys');
    final url1 = _parseEnv(raw, 'SUPABASE_URL');
    final key1 = _parseEnv(raw, 'SUPABASE_ANON') ?? _parseEnv(raw, 'SUPABASE_PUBLISHABLE_KEY');
    if (url1 != null && key1 != null) return (url: url1, key: key1);
  } catch (_) {}

  // 4) من ملف على القرص جنب المشروع (للديستوب والتطوير)
  try {
    final f = File('.env.keys');
    if (await f.exists()) {
      final raw = await f.readAsString();
      final url2 = _parseEnv(raw, 'SUPABASE_URL');
      final key2 = _parseEnv(raw, 'SUPABASE_ANON') ?? _parseEnv(raw, 'SUPABASE_PUBLISHABLE_KEY');
      if (url2 != null && key2 != null) return (url: url2, key: key2);
    }
  } catch (_) {}

  throw StateError('Supabase keys not found — تأكد من وجود .env.keys');
}

String? _parseEnv(String raw, String name) {
  for (final line in raw.split('\n')) {
    final t = line.trim();
    if (t.isEmpty || t.startsWith('#')) continue;
    if (t.startsWith('$name=')) return t.substring('$name='.length).trim();
  }
  return null;
}

Future<void> initSupabase() async {
  final keys = await _loadKeys();
  await Supabase.initialize(
    url: keys.url,
    anonKey: keys.key,
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
    ),
    realtimeClientOptions: const RealtimeClientOptions(
      logLevel: RealtimeLogLevel.info,
    ),
  );
}

SupabaseClient get supabase => Supabase.instance.client;

/// للوصول السريع لـ auth
GoTrueClient get auth => supabase.auth;