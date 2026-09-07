/// Preview واختبار شاشة العمليات ببيانات ثابتة.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:baytna/core/theme/app_theme.dart';
import 'package:baytna/data/models/models.dart';
import 'package:baytna/features/transactions/operations_screen.dart';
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
      id: 'tx-grocery',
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
      id: 'tx-bills',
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
      id: 'tx-salary',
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

void main() {
  setUpAll(_loadFonts);

  testWidgets('preview operations screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedWorkspaceIdProvider.overrideWith((ref) => _workspace.id),
          selectedWorkspaceProvider.overrideWith((ref) async => _workspace),
          operationsProvider.overrideWith((ref) async => _records),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const Directionality(
            textDirection: ui.TextDirection.rtl,
            child: OperationsScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('بقالة'), findsOneWidget);
    expect(find.text('فواتير'), findsOneWidget);
    expect(find.text('راتب'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/operations.png'),
    );
  });

  testWidgets('filters operations by expense', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedWorkspaceIdProvider.overrideWith((ref) => _workspace.id),
          selectedWorkspaceProvider.overrideWith((ref) async => _workspace),
          operationsProvider.overrideWith((ref) async => _records),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const OperationsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('صرف'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('بقالة'), findsOneWidget);
    expect(find.text('فواتير'), findsOneWidget);
    expect(find.text('راتب'), findsNothing);
  });

  testWidgets('filters by last week and grocery category', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedWorkspaceIdProvider.overrideWith((ref) => _workspace.id),
          selectedWorkspaceProvider.overrideWith((ref) async => _workspace),
          operationsProvider.overrideWith((ref) async => _records),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const OperationsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('كل الأوقات'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('الأسبوع الماضي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('كل التصنيفات'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('بقالة').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      find.byKey(const ValueKey('operation-card-tx-grocery')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('operation-card-tx-bills')), findsNothing);
    expect(
      find.byKey(const ValueKey('operation-card-tx-salary')),
      findsNothing,
    );
  });
}
