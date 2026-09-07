/// Preview واختبار شاشة التقرير ببيانات ثابتة
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:baytna/core/theme/app_theme.dart';
import 'package:baytna/data/models/models.dart';
import 'package:baytna/features/reports/report_screen.dart';
import 'package:baytna/state/providers/report_providers.dart';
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

ReportSummary _fakeReport(bool weekly) {
  return ReportSummary(
    expenseTry: weekly ? 3200 : 12500,
    incomeTry: weekly ? 4800 : 18000,
    expenseUsd: 12,
    incomeUsd: 0,
    prevExpenseTry: weekly ? 2800 : 11000,
    prevIncomeTry: weekly ? 4500 : 17500,
    topCategories: {
      'بقالة': weekly ? 1200 : 4200,
      'فواتير': weekly ? 850 : 3100,
      'مواصلات': weekly ? 600 : 2100,
      'مأكولات': 400,
    },
    periodStart: weekly ? DateTime(2026, 8, 25) : DateTime(2026, 8, 1),
    periodEnd: weekly ? DateTime(2026, 9, 1) : DateTime(2026, 9, 1),
  );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('preview weekly report', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedWorkspaceIdProvider.overrideWith((ref) => _workspace.id),
          selectedWorkspaceProvider.overrideWith((ref) async => _workspace),
          weeklyReportProvider.overrideWith((ref) async => _fakeReport(true)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const Directionality(
            textDirection: ui.TextDirection.rtl,
            child: ReportScreen(period: 'weekly'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('تقرير أسبوعي'), findsOneWidget);
    expect(find.text('ملخص الأسبوع'), findsOneWidget);
    expect(find.text('صرف'), findsWidgets);
    expect(find.text('أكثر التصنيفات'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/report_weekly.png'),
    );
  });

  testWidgets('preview monthly report', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedWorkspaceIdProvider.overrideWith((ref) => _workspace.id),
          selectedWorkspaceProvider.overrideWith((ref) async => _workspace),
          monthlyReportProvider.overrideWith((ref) async => _fakeReport(false)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const Directionality(
            textDirection: ui.TextDirection.rtl,
            child: ReportScreen(period: 'monthly'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('تقرير شهري'), findsOneWidget);
    expect(find.text('ملخص الشهر'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/report_monthly.png'),
    );
  });
}
