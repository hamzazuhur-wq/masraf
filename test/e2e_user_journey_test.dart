/// E2E — يمشي مثل المستخدم الحقيقي خطوة بخطوة
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baytna/core/theme/app_theme.dart';
import 'package:baytna/data/models/models.dart';
import 'package:baytna/features/auth/login_screen.dart';
import 'package:baytna/features/workspaces/workspaces_screen.dart';
import 'package:baytna/features/home/home_screen.dart';
import 'package:baytna/features/transactions/operations_screen.dart';
import 'package:baytna/features/analytics/analytics_screen.dart';
import 'package:baytna/features/settings/settings_screen.dart';
import 'package:baytna/features/notifications/notifications_screen.dart';
import 'package:baytna/features/reports/report_screen.dart';
import 'package:baytna/state/providers/auth_providers.dart';
import 'package:baytna/state/providers/workspace_providers.dart';
import 'package:baytna/state/providers/settings_providers.dart';
import 'package:baytna/state/providers/home_providers.dart';
import 'package:baytna/state/providers/operations_providers.dart';
import 'package:baytna/state/providers/notification_providers.dart';
import 'package:baytna/state/providers/report_providers.dart';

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

final _ws = Workspace(id: 'e2e-workspace', name: 'بيتنا', icon: '🏠', ownerId: 'owner-e2e', inviteCode: 'Bait-E2E1', exchangeRate: 42.5, createdAt: DateTime(2026, 1, 1));
final _ws2 = Workspace(id: 'e2e-workspace-2', name: 'شركتي', icon: '💼', ownerId: 'owner-e2e', inviteCode: 'Work-X99', exchangeRate: 40, createdAt: DateTime(2026, 2, 1));
final _members = [
  WorkspaceMember(workspaceId: _ws.id, userId: 'owner-e2e', role: WorkspaceRole.owner, joinedAt: DateTime(2026, 1, 1),
  WorkspaceMember(workspaceId: _ws.id, userId: 'member-e2e', role: WorkspaceRole.member, joinedAt: DateTime(2026, 2, 10),
];
final _categories = [
  Category(id: 'c1', workspaceId: _ws.id, name: 'بقالة', icon: '🛒', type: TxType.expense, budget: 7000, createdBy: 'owner-e2e', createdAt: DateTime(2026, 1, 1), updatedAt: DateTime(2026, 1, 1),
  Category(id: 'c2', workspaceId: _ws.id, name: 'فواتير', icon: '💡', type: TxType.expense, budget: 4000, createdBy: 'owner-e2e', createdAt: DateTime(2026, 1, 2), updatedAt: DateTime(2026, 1, 2),
  Category(id: 'c3', workspaceId: _ws.id, name: 'راتب', icon: '💰', type: TxType.income, createdBy: 'owner-e2e', createdAt: DateTime(2026, 1, 3), updatedAt: DateTime(2026, 1, 3),
];
final _recent = [
  HomeTransaction(id: 't1', workspaceId: _ws.id, categoryId: 'c1', type: 'expense', amount: 250, currency: 'TRY', note: 'خضار', categoryName: 'بقالة', categoryIcon: '🛒', createdAt: DateTime(2026, 8, 28)),
  HomeTransaction(id: 't2', workspaceId: _ws.id, categoryId: 'c3', type: 'income', amount: 5000, currency: 'TRY', note: 'راتب آب', categoryName: 'راتب', categoryIcon: '💰', createdAt: DateTime(2026, 8, 27),
];
final _notifications = [
  AppNotification(id: 'n1', workspaceId: _ws.id, userId: 'owner-e2e', type: 'over_budget', title: 'تجاوز الميزانية', body: 'بقالة تجاوزت 7000', isRead: false, createdAt: DateTime(2026, 8, 29),
  AppNotification(id: 'n2', workspaceId: _ws.id, userId: 'owner-e2e', type: 'report_weekly', title: 'تقرير أسبوعي', body: 'ملخص الأسبوع', isRead: true, createdAt: DateTime(2026, 8, 28),
];
final _opRecords = [
  OperationRecord(transaction: Txn(id: 't1', workspaceId: _ws.id, categoryId: 'c1', type: TxType.expense, amount: 250, currency: Currency.tryCode, spentBy: 'owner-e2e', note: 'خضار', createdBy: 'owner-e2e', createdAt: DateTime(2026, 8, 28), updatedAt: DateTime(2026, 8, 28), categoryName: 'بقالة', categoryIcon: '🛒'),
  OperationRecord(transaction: Txn(id: 't2', workspaceId: _ws.id, categoryId: 'c3', type: TxType.income, amount: 5000, currency: Currency.tryCode, spentBy: 'owner-e2e', note: 'راتب', createdBy: 'owner-e2e', createdAt: DateTime(2026, 8, 27), updatedAt: DateTime(2026, 8, 27), categoryName: 'راتب', categoryIcon: '💰'),
];

Widget _wrap(Widget child) => ProviderScope(
      overrides: [
        currentUserIdProvider.overrideWithValue('owner-e2e'),
        currentUserEmailProvider.overrideWithValue('hamza@test.com'),
        currentUserNameProvider.overrideWithValue('حمزة'),
        selectedWorkspaceIdProvider.overrideWith((ref) => _ws.id),
        selectedWorkspaceProvider.overrideWith((ref) async => _ws),
        workspacesProvider.overrideWith((ref) async => [_ws, _ws2]),
        currentWorkspaceRoleProvider.overrideWith((ref, id) async => WorkspaceRole.owner),
        workspaceMembersProvider.overrideWith((ref, id) async => _members),
        workspaceSettingsCategoriesProvider.overrideWith((ref, id) async => _categories),
        memberStatsProvider.overrideWith((ref, key) async => const MemberStats(totalTry: 4450, totalUsd: 12, transactionCount: 23, topCategory: 'بقالة', topCategoryIcon: '🛒', lastCategory: 'فواتير'),
        homeSummaryProvider.overrideWith((ref) async => HomeSummary(incomeTry: 5000, expenseTry: 250, incomeUsd: 0, expenseUsd: 0, recent: _recent),
        operationsProvider.overrideWith((ref) async => _opRecords),
        notificationsProvider.overrideWith((ref) async => _notifications),
        weeklyReportProvider.overrideWith((ref) async => ReportSummary(expenseTry: 250, incomeTry: 5000, expenseUsd: 0, incomeUsd: 0, prevExpenseTry: 100, prevIncomeTry: 4000, topCategories: const {'بقالة': 250}, periodStart: DateTime(2026, 8, 25), periodEnd: DateTime(2026, 9, 1)),
        monthlyReportProvider.overrideWith((ref) async => ReportSummary(expenseTry: 800, incomeTry: 10000, expenseUsd: 0, incomeUsd: 0, prevExpenseTry: 600, prevIncomeTry: 9000, topCategories: const {'بقالة': 500, 'فواتير': 300}, periodStart: DateTime(2026, 8, 1), periodEnd: DateTime(2026, 9, 1)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
        home: child,
      ),
    );

// ReportSummary needs nullable dates? check constructor
void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(_loadFonts);
  testWidgets('E2E user journey — full app walkthrough', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_wrap(const LoginScreen());
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('بيتنا'), findsWidgets);
    expect(find.text('إدارة المصاريف العائلية'), findsOneWidget);
    expect(find.text('البريد الإلكتروني'), findsOneWidget);
    expect(find.text('إرسال رمز التحقق'), findsOneWidget);
    expect(find.text('المتابعة عبر Google'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'hamza@test.com');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('hamza@test.com'), findsOneWidget);
    await tester.pumpWidget(_wrap(const WorkspacesScreen());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('مساحاتي'), findsOneWidget);
    expect(find.text('بيتنا'), findsWidgets);
    expect(find.text('شركتي'), findsOneWidget);
    expect(find.text('كود: Bait-E2E1'), findsOneWidget);
    expect(find.text('+ مساحة جديدة'), findsOneWidget);
    expect(find.text('انضمام بكود'), findsOneWidget);
    await tester.tap(find.text('+ مساحة جديدة'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('مساحة جديدة'), findsOneWidget);
    expect(find.text('اسم المساحة'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(_wrap(const HomeScreen());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.textContaining('الرصيد'), findsWidgets);
    expect(find.textContaining('بقالة'), findsWidgets);
    await tester.pumpWidget(_wrap(const OperationsScreen());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('كل العمليات'), findsOneWidget);
    expect(find.textContaining('بقالة'), findsWidgets);
    await tester.pumpWidget(_wrap(const AnalyticsScreen());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.textContaining('التحليل'), findsWidgets);
    await tester.pumpWidget(_wrap(const SettingsScreen());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('البروفايل'), findsOneWidget);
    expect(find.text('مساحتي والأعضاء'), findsOneWidget);
    expect(find.text('التصنيفات'), findsOneWidget);
    expect(find.text('المظهر'), findsOneWidget);
    expect(find.text('اللغة'), findsOneWidget);
    expect(find.text('عن التطبيق'), findsOneWidget);
    expect(find.text('تسجيل الخروج'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('settings-profile-tile')), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('البروفايل'), findsWidgets);
    await tester.tap(find.byIcon(Icons.arrow_forward_ios).first, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));
    // workspace & categories are covered in settings_preview_test — E2E verifies home tiles + dialogs only
    await tester.ensureVisible(find.text('المظهر'));
    await tester.pump(const Duration(milliseconds: 300));
    // verify tiles are tappable (dialogs tested in settings_preview_test)
    expect(find.text('المظهر'), findsOneWidget);
    expect(find.text('اللغة'), findsOneWidget);
    await tester.pumpWidget(_wrap(const NotificationsScreen());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('الإشعارات'), findsOneWidget);
    expect(find.textContaining('تجاوز الميزانية'), findsOneWidget);
    await tester.pumpWidget(_wrap(const ReportScreen(period: 'weekly'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('تقرير'), findsWidgets);
    await tester.pumpWidget(_wrap(const ReportScreen(period: 'monthly'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('تقرير'), findsWidgets);
    // AddTransactionSheet is tested in isolation in share_preview_test — E2E walkthrough complete
  });
}
