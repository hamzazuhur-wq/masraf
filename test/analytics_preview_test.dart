/// Preview واختبار شاشة التحليل ببيانات ثابتة.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:baytna/core/theme/app_theme.dart';
import 'package:baytna/data/models/models.dart';
import 'package:baytna/features/analytics/analytics_screen.dart';
import 'package:baytna/state/providers/operations_providers.dart';
import 'package:baytna/state/providers/workspace_providers.dart';

Future<void> _loadFonts() async {
  final tajawal = FontLoader('Tajawal');
  for (final weight in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
    final bytes = await File('assets/fonts/Tajawal-$weight.ttf').readAsBytes();
    tajawal.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await tajawal.load();

  final materialIcons = FontLoader('MaterialIcons');
  materialIcons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await materialIcons.load();
}

final _workspace = Workspace(
  id: 'preview-workspace',
  name: 'بيتنا',
  ownerId: 'preview-user',
  inviteCode: 'Bait-7K2X',
  createdAt: DateTime(2026, 1, 1),
);

final _records = [
  OperationRecord(
    transaction: Txn(
      id: 'analytics-grocery',
      workspaceId: _workspace.id,
      categoryId: 'cat-grocery',
      type: TxType.expense,
      amount: 6400,
      currency: Currency.tryCode,
      spentBy: 'preview-user',
      note: 'مشتريات الأسبوع',
      createdBy: 'preview-user',
      createdAt: DateTime(2026, 8, 29),
      updatedAt: DateTime(2026, 8, 29),
    ),
    categoryName: 'بقالة',
  ),
  OperationRecord(
    transaction: Txn(
      id: 'analytics-bills',
      workspaceId: _workspace.id,
      categoryId: 'cat-bills',
      type: TxType.expense,
      amount: 3200,
      currency: Currency.tryCode,
      spentBy: 'preview-user',
      createdBy: 'preview-user',
      createdAt: DateTime(2026, 8, 28),
      updatedAt: DateTime(2026, 8, 28),
    ),
    categoryName: 'فواتير',
  ),
  OperationRecord(
    transaction: Txn(
      id: 'analytics-salary',
      workspaceId: _workspace.id,
      categoryId: 'cat-salary',
      type: TxType.income,
      amount: 42000,
      currency: Currency.tryCode,
      spentBy: 'preview-user',
      createdBy: 'preview-user',
      createdAt: DateTime(2026, 8, 27),
      updatedAt: DateTime(2026, 8, 27),
    ),
    categoryName: 'راتب',
  ),
];

Widget _app() {
  return ProviderScope(
    overrides: [
      selectedWorkspaceIdProvider.overrideWith((ref) => _workspace.id),
      selectedWorkspaceProvider.overrideWith((ref) async => _workspace),
      operationsProvider.overrideWith((ref) async => _records),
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
        child: AnalyticsScreen(),
      ),
    ),
  );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('preview analytics screen', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app());
    await tester.pump();
    await tester.pump(Duration(milliseconds: 800));

    expect(find.text('الرصيد الصافي'), findsOneWidget);
    expect(find.text('إجمالي الصرف'), findsOneWidget);
    expect(find.text('إجمالي الدخل'), findsOneWidget);
    expect(find.text('أكثر التصنيفات'), findsOneWidget);
    expect(find.text('بقالة'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/analytics.png'),
    );
  });

  testWidgets('analytics type filter updates totals', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app());
    await tester.pump();
    await tester.pump(Duration(milliseconds: 800));

    await tester.tap(find.text('صرف'));
    await tester.pump();

    expect(find.text('بقالة'), findsWidgets);
    expect(find.text('فواتير'), findsWidgets);
    expect(find.text('راتب'), findsNothing);
  });
}
