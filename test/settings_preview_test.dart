/// Preview واختبارات شاشة الإعدادات وحواجز الصلاحيات.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:baytna/core/theme/app_theme.dart';
import 'package:baytna/data/models/models.dart';
import 'package:baytna/features/settings/settings_screen.dart';
import 'package:baytna/state/providers/auth_providers.dart';
import 'package:baytna/state/providers/settings_providers.dart';
import 'package:baytna/state/providers/workspace_providers.dart';

Future<void> _loadFonts() async {
  final tajawal = FontLoader('Tajawal');
  for (final weight in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
    final bytes = await File('assets/fonts/Tajawal-$weight.ttf').readAsBytes();
    tajawal.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await tajawal.load();

  final icons = FontLoader('MaterialIcons');
  icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

final _workspace = Workspace(
  id: 'settings-preview-workspace',
  name: 'بيتنا',
  icon: '🏠',
  ownerId: 'owner-preview',
  inviteCode: 'Bait-7K2X',
  exchangeRate: 40,
  createdAt: DateTime(2026, 1, 1),
);

final _members = [
  WorkspaceMember(
    workspaceId: _workspace.id,
    userId: 'owner-preview',
    role: WorkspaceRole.owner,
    joinedAt: DateTime(2026, 1, 1),
  ),
  WorkspaceMember(
    workspaceId: _workspace.id,
    userId: 'member-123456',
    role: WorkspaceRole.member,
    joinedAt: DateTime(2026, 2, 10),
  ),
];

final _categories = [
  Category(
    id: 'settings-grocery',
    workspaceId: _workspace.id,
    name: 'بقالة',
    icon: '🛒',
    type: TxType.expense,
    budget: 7000,
    createdBy: _workspace.ownerId,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  ),
  Category(
    id: 'settings-bills',
    workspaceId: _workspace.id,
    name: 'فواتير',
    icon: '💡',
    type: TxType.expense,
    budget: 4000,
    createdBy: _workspace.ownerId,
    createdAt: DateTime(2026, 1, 2),
    updatedAt: DateTime(2026, 1, 2),
  ),
  Category(
    id: 'settings-salary',
    workspaceId: _workspace.id,
    name: 'راتب',
    icon: '💰',
    type: TxType.income,
    createdBy: _workspace.ownerId,
    createdAt: DateTime(2026, 1, 3),
    updatedAt: DateTime(2026, 1, 3),
  ),
];

Widget _app({required WorkspaceRole role}) {
  final uid = role == WorkspaceRole.owner ? 'owner-preview' : 'member-123456';
  return ProviderScope(
    overrides: [
      currentUserIdProvider.overrideWithValue(uid),
      currentUserEmailProvider.overrideWithValue('hamza@example.com'),
      currentUserNameProvider.overrideWithValue('حمزة'),
      selectedWorkspaceIdProvider.overrideWith((ref) => _workspace.id),
      selectedWorkspaceProvider.overrideWith((ref) async => _workspace),
      currentWorkspaceRoleProvider.overrideWith((ref, id) async => role),
      workspaceMembersProvider.overrideWith((ref, id) async => _members),
      workspaceSettingsCategoriesProvider.overrideWith(
        (ref, id) async => _categories,
      ),
      memberStatsProvider.overrideWith(
        (ref, key) async => const MemberStats(
          totalTry: 4450,
          totalUsd: 12,
          transactionCount: 23,
          topCategory: 'بقالة',
          topCategoryIcon: '🛒',
          lastCategory: 'فواتير',
        ),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SettingsScreen(),
    ),
  );
}

void _setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('preview settings home', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app(role: WorkspaceRole.owner));
    await tester.pumpAndSettle();

    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('مساحتي والأعضاء'), findsOneWidget);
    expect(find.text('التصنيفات'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/settings.png'),
    );
  });

  testWidgets('owner can open workspace and categories management', (
    tester,
  ) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app(role: WorkspaceRole.owner));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('settings-workspace-tile')));
    await tester.pumpAndSettle();
    expect(find.text('كود الدعوة: Bait-7K2X'), findsOneWidget);
    expect(find.byTooltip('إزالة العضو'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_forward_ios).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-categories-tile')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('إضافة تصنيف'), findsOneWidget);
    expect(find.byTooltip('حذف التصنيف'), findsNWidgets(3));
  });

  testWidgets('member sees settings without management controls', (
    tester,
  ) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app(role: WorkspaceRole.member));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('settings-workspace-tile')));
    await tester.pumpAndSettle();
    expect(find.text('دورك: عضو'), findsOneWidget);
    expect(find.byTooltip('إزالة العضو'), findsNothing);
    expect(find.text('تعديل سعر الصرف متاح للمالك فقط'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_forward_ios).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-categories-tile')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('إضافة تصنيف'), findsNothing);
    expect(find.byTooltip('حذف التصنيف'), findsNothing);
  });

  testWidgets('member card opens scoped member details', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app(role: WorkspaceRole.owner));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('settings-workspace-tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('member-card-member-123456')));
    await tester.pumpAndSettle();

    expect(find.text('تفاصيل العضو'), findsOneWidget);
    expect(find.text('إحصائياته في هذه المساحة'), findsOneWidget);
    expect(find.text('أعلى بند صرف'), findsOneWidget);
    expect(find.textContaining('بقالة'), findsOneWidget);
  });

  testWidgets('settings profile and appearance entries are reachable', (
    tester,
  ) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app(role: WorkspaceRole.member));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('settings-profile-tile')));
    await tester.pumpAndSettle();
    expect(find.text('البروفايل'), findsOneWidget);
    expect(find.text('تعديل الاسم'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_forward_ios));
    await tester.pumpAndSettle();

    await tester.tap(find.text('المظهر'));
    await tester.pumpAndSettle();
    expect(find.text('حسب الجهاز'), findsOneWidget);
    await tester.tap(find.text('داكن'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });
}
