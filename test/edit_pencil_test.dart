import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baytna/core/theme/app_theme.dart';
import 'package:baytna/data/models/models.dart';
import 'package:baytna/features/home/home_screen.dart';
import 'package:baytna/features/transactions/operations_screen.dart';
import 'package:baytna/state/providers/home_providers.dart';
import 'package:baytna/state/providers/operations_providers.dart';
import 'package:baytna/state/providers/workspace_providers.dart';
import 'package:baytna/state/providers/auth_providers.dart';
import 'package:baytna/state/providers/transaction_providers.dart';

Future<void> _loadFonts() async {
  final tajawal = FontLoader('Tajawal');
  for (final w in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
    final bytes = await File('assets/fonts/Tajawal-$w.ttf').readAsBytes();
    tajawal.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await tajawal.load();
  final icons = FontLoader('MaterialIcons');
  icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('operation card shows pencil icon on top-right', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ws = Workspace(id: 'ws1', name: 'بيتنا', ownerId: 'u1', inviteCode: 'Bait-123', createdAt: DateTime(2026, 1, 1));
    final cats = [
      Category(id: 'c1', workspaceId: 'ws1', name: 'بقالة', icon: '🛒', type: TxType.expense, createdBy: 'u1', createdAt: DateTime(2026, 1, 1), updatedAt: DateTime(2026, 1, 1),
      Category(id: 'c2', workspaceId: 'ws1', name: 'راتب', icon: '💰', type: TxType.income, createdBy: 'u1', createdAt: DateTime(2026, 1, 1), updatedAt: DateTime(2026, 1, 1),
    ];
    final ops = [
      OperationRecord(
        transaction: Txn(id: 't1', workspaceId: 'ws1', categoryId: 'c1', type: TxType.expense, amount: 6000, currency: Currency.tryCode, spentBy: 'u1', note: 'خضار', createdBy: 'u1', createdAt: DateTime(2026, 8, 28), updatedAt: DateTime(2026, 8, 28),
        categoryName: 'بقالة',
        categoryIcon: '🛒',
      ),
      OperationRecord(
        transaction: Txn(id: 't2', workspaceId: 'ws1', categoryId: 'c2', type: TxType.income, amount: 42000, currency: Currency.tryCode, spentBy: 'u1', note: 'راتب', createdBy: 'u1', createdAt: DateTime(2026, 8, 27), updatedAt: DateTime(2026, 8, 27),
        categoryName: 'راتب',
        categoryIcon: '💰',
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedWorkspaceIdProvider.overrideWith((ref) => 'ws1'),
          selectedWorkspaceProvider.overrideWith((ref) async => ws),
          operationsProvider.overrideWith((ref) async => ops),
          workspaceCategoriesProvider.overrideWith((ref, id) async => cats),
          currentUserIdProvider.overrideWithValue('u1'),
          homeSummaryProvider.overrideWith((ref) async => HomeSummary(
                incomeTry: 42000,
                expenseTry: 6000,
                recent: [
                  HomeTransaction(id: 't1', workspaceId: 'ws1', categoryId: 'c1', type: 'expense', amount: 6000, currency: 'TRY', note: 'خضار', categoryName: 'بقالة', categoryIcon: '🛒', createdAt: DateTime(2026, 8, 28)),
                ],
              ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const OperationsScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    // each card should have exactly one edit icon
    expect(find.byIcon(Icons.edit_outlined), findsNWidgets(2));

    // tapping edit should open edit sheet with "تعديل العملية"
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('تعديل العملية'), findsOneWidget);
    expect(find.text('حفظ التعديل'), findsOneWidget);
    expect(find.text('حذف العملية'), findsOneWidget);
    // amount should be prefilled as 6000 (without decimals ideally, but check)
    expect(find.textContaining('6000'), findsWidgets);
  });

  testWidgets('home recent card shows pencil icon and opens edit', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ws = Workspace(id: 'ws1', name: 'بيتنا', ownerId: 'u1', inviteCode: 'Bait-123', createdAt: DateTime(2026, 1, 1));
    final cats = [
      Category(id: 'c1', workspaceId: 'ws1', name: 'بقالة', icon: '🛒', type: TxType.expense, createdBy: 'u1', createdAt: DateTime(2026, 1, 1), updatedAt: DateTime(2026, 1, 1),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedWorkspaceIdProvider.overrideWith((ref) => 'ws1'),
          selectedWorkspaceProvider.overrideWith((ref) async => ws),
          homeSummaryProvider.overrideWith((ref) async => HomeSummary(
                incomeTry: 1000,
                expenseTry: 250,
                recent: [
                  HomeTransaction(id: 't1', workspaceId: 'ws1', categoryId: 'c1', type: 'expense', amount: 250, currency: 'TRY', note: 'خضار', categoryName: 'بقالة', categoryIcon: '🛒', createdAt: DateTime(2026, 8, 28)),
                ],
              )),
          workspaceCategoriesProvider.overrideWith((ref, id) async => cats),
          currentUserIdProvider.overrideWithValue('u1'),
          currentUserEmailProvider.overrideWithValue('hamza@test.com'),
          operationsProvider.overrideWith((ref) async => []),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('تعديل العملية'), findsOneWidget);
  });
}
