/// تهيئة Supabase client — PKCE flow للـ OAuth
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_config.dart';

Future<void> initSupabase() async {
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.effectiveKey,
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