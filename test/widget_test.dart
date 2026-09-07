// Smoke test — يتأكد أن التطبيق الأساسي يعرض شاشة الدخول.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:baytna/main.dart';
import 'package:baytna/state/providers/auth_providers.dart';

void main() {
  testWidgets('يعرض عنوان بيتنا', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(
              const AuthState(AuthChangeEvent.initialSession, null),
            ),
          ),
        ],
        child: const BaytnaApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('بيتنا'), findsOneWidget);
  });
}
