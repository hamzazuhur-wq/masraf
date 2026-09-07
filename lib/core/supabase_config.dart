/// إعدادات Supabase — المفاتيح تُحقن عبر --dart-define (بدون أسرار بالكود)
/// تشغيل: flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON=...
library;

class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  // يدعم المفتاح القديم anon والجديد publishable (sb_publishable_...)
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON',
    defaultValue: '',
  );
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );
  static String get effectiveKey =>
      publishableKey.isNotEmpty ? publishableKey : anonKey;

  static bool get isConfigured => url.isNotEmpty && effectiveKey.isNotEmpty;
}