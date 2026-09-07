/// Preview للرئيسية ببيانات ثابتة — يرندر HomeScreen الحقيقي.
library;

import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:baytna/core/theme/app_theme.dart';
import 'package:baytna/features/home/home_screen.dart';
import 'package:baytna/data/models/models.dart';
import 'package:baytna/state/providers/auth_providers.dart';
import 'package:baytna/state/providers/home_providers.dart';
import 'package:baytna/state/providers/workspace_providers.dart';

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

void main() {
  setUpAll(_loadFonts);
  testWidgets('preview real home screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final workspace = Workspace(
      id: 'preview-workspace',
      name: 'بيتنا',
      ownerId: 'preview-user',
      inviteCode: 'Bait-7K2X',
      createdAt: DateTime(2026, 1, 1),
    );
    final summary = HomeSummary(
      incomeTry: 42000,
      expenseTry: 18750,
      incomeUsd: 100,
      expenseUsd: 35,
      recent: [
        HomeTransaction(
          id: 't1',
          workspaceId: 'preview-workspace',
          categoryId: 'c1',
          type: 'expense',
          amount: 6400,
          currency: 'TRY',
          categoryName: 'بقالة',
          categoryIcon: '🛒',
          createdAt: DateTime(2026, 8, 29),
        ),
        HomeTransaction(
          id: 't2',
          workspaceId: 'preview-workspace',
          categoryId: 'c2',
          type: 'expense',
          amount: 3200,
          currency: 'TRY',
          categoryName: 'فواتير',
          categoryIcon: '💡',
          createdAt: DateTime(2026, 8, 28),
        ),
        HomeTransaction(
          id: 't3',
          workspaceId: 'preview-workspace',
          categoryId: 'c3',
          type: 'income',
          amount: 42000,
          currency: 'TRY',
          categoryName: 'راتب',
          categoryIcon: '💰',
          createdAt: DateTime(2026, 8, 27),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedWorkspaceIdProvider.overrideWith((ref) => workspace.id),
          selectedWorkspaceProvider.overrideWith((ref) async => workspace),
          homeSummaryProvider.overrideWith((ref) async => summary),
          currentUserEmailProvider.overrideWith((ref) => 'hamza@example.com'),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(),
          home: const Directionality(
            textDirection: ui.TextDirection.rtl,
            child: HomeScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/home.png'),
    );
  });
}
