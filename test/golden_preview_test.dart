/// Golden previews — يرندر الـ widgets الحقيقية لصور PNG (بدون emulator)
/// شغّله: flutter test --update-goldens test/golden_preview_test.dart
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baytna/core/theme/tokens.dart';
import 'package:baytna/core/theme/app_theme.dart';
import 'package:baytna/core/widgets/glass_card.dart';
import 'package:baytna/core/widgets/app_nav_bar.dart';
import 'package:baytna/core/widgets/app_top_bar.dart';
import 'package:baytna/core/widgets/app_button.dart';
import 'package:baytna/core/widgets/app_sheet.dart';
import 'package:baytna/core/widgets/amount_keypad.dart';
import 'package:baytna/core/widgets/spatial_backdrop.dart';

void _noop(String _) {}

Future<void> _loadFonts() async {
  final tajawal = FontLoader('Tajawal');
  for (final w in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
    final bytes = await File('assets/fonts/Tajawal-$w.ttf').readAsBytes();
    tajawal.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await tajawal.load();

  final materialIcons = FontLoader('MaterialIcons');
  materialIcons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await materialIcons.load();
}

Future<void> _render(WidgetTester t, Widget child) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        backgroundColor: AppTokens.bg,
        body: SpatialBackdrop(
          child: Directionality(textDirection: TextDirection.rtl, child: child),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Widget _login() => Center(
  child: SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: GlassCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('بيتنا', style: AppTokens.display),
          const SizedBox(height: 6),
          Text('إدارة المصاريف العائلية', style: AppTokens.caption),
          const SizedBox(height: 24),
          const TextField(
            keyboardType: TextInputType.emailAddress,
            textAlign: TextAlign.right,
            decoration: InputDecoration(
              hintText: 'البريد الإلكتروني',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 12),
          AppButton(label: 'إرسال رمز التحقق', onPressed: () {}),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.g_mobiledata, color: AppTokens.ink),
            label: const Text(
              'المتابعة عبر Google',
              style: TextStyle(color: AppTokens.ink),
            ),
          ),
        ],
      ),
    ),
  ),
);

Widget _workspaces() => Column(
  children: [
    const AppTopBar(title: 'مساحاتي'),
    Expanded(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  GlassCard(
                    onTap: () {},
                    child: Row(
                      children: [
                        const Text('🏠', style: TextStyle(fontSize: 32)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('بيتنا', style: AppTokens.body),
                              Text('كود: Bait-7K2X', style: AppTokens.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    onTap: () {},
                    child: Row(
                      children: [
                        const Text('💻', style: TextStyle(fontSize: 32)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('شركة التقني', style: AppTokens.body),
                              Text('كود: Tech-3M9Q', style: AppTokens.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppButton(label: '+ مساحة جديدة', onPressed: () {}),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTokens.hairline),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'انضمام بكود',
                      style: TextStyle(color: AppTokens.ink),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  ],
);

Widget _nav() => Center(child: AppNavBar(currentIndex: 0, onTap: (_) {}));

Widget _topbar() => Center(
  child: AppTopBar(
    title: 'الرئيسية',
    unreadCount: 2,
    trailing: const CircleAvatar(
      backgroundColor: AppTokens.ink,
      child: Text('ح', style: TextStyle(color: AppTokens.bg),
    ),
  ),
);

Widget _sheet() => Center(
  child: AppSheet(
    title: 'إضافة عملية',
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [const CurrencyChip(currency: '₺', onChanged: _noop)],
        ),
        const SizedBox(height: 12),
        Text('1,250 ₺', style: AppTokens.h1),
        const SizedBox(height: 12),
        const AmountKeypad(value: '1250', onChanged: _noop),
        const SizedBox(height: 12),
        AppButton(label: 'حفظ', onPressed: () {}),
      ],
    ),
  ),
);

void main() {
  setUpAll(_loadFonts);

  testWidgets('preview login', (t) async {
    await _render(t, _login());
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/login.png'),
    );
  });

  testWidgets('preview workspaces', (t) async {
    await _render(t, _workspaces());
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/workspaces.png'),
    );
  });

  testWidgets('preview navbar', (t) async {
    await _render(t, _nav());
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/navbar.png'),
    );
  });

  testWidgets('preview topbar', (t) async {
    await _render(t, _topbar());
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/topbar.png'),
    );
  });

  testWidgets('preview sheet', (t) async {
    await _render(t, _sheet());
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/sheet.png'),
    );
  });
}
