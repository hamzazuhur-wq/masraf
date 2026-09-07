/// Preview واختبار شاشة الإشعارات ببيانات ثابتة
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:baytna/core/theme/app_theme.dart';
import 'package:baytna/data/models/models.dart';
import 'package:baytna/features/notifications/notifications_screen.dart';
import 'package:baytna/state/providers/notification_providers.dart';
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

final _notifications = [
  AppNotification(
    id: 'notif-over-budget',
    workspaceId: _workspace.id,
    userId: 'preview-user',
    type: 'over_budget',
    title: 'تجاوزت الميزانية',
    body: 'تجاوزت ميزانية فواتير بـ 850 ₺',
    isRead: false,
    createdAt: DateTime(2026, 8, 29),
  ),
  AppNotification(
    id: 'notif-weekly',
    workspaceId: _workspace.id,
    userId: 'preview-user',
    type: 'report_weekly',
    title: 'تقريرك الأسبوعي',
    body: 'صرف 3,980 ₺، أوفرت 620 ₺',
    isRead: false,
    createdAt: DateTime(2026, 8, 28),
  ),
  AppNotification(
    id: 'notif-monthly',
    workspaceId: _workspace.id,
    userId: 'preview-user',
    type: 'report_monthly',
    title: 'تقرير شهري',
    body: 'رصيد 2,550 ₺',
    isRead: true,
    createdAt: DateTime(2026, 8, 27),
  ),
];

void main() {
  setUpAll(_loadFonts);

  testWidgets('preview notifications screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedWorkspaceIdProvider.overrideWith((ref) => _workspace.id),
          selectedWorkspaceProvider.overrideWith((ref) async => _workspace),
          notificationsProvider.overrideWith((ref) async => _notifications),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const Directionality(
            textDirection: ui.TextDirection.rtl,
            child: NotificationsScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('الإشعارات'), findsOneWidget);
    expect(find.text('تجاوزت الميزانية'), findsOneWidget);
    expect(find.text('تقريرك الأسبوعي'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/notifications.png'),
    );
  });

  testWidgets('filters notifications by unread and type', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedWorkspaceIdProvider.overrideWith((ref) => _workspace.id),
          selectedWorkspaceProvider.overrideWith((ref) async => _workspace),
          notificationsProvider.overrideWith((ref) async => _notifications),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const NotificationsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // فلتر النوع إلى تجاوز ميزانية فقط
    await tester.tap(find.text('كل الأنواع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('تجاوز ميزانية'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('تجاوزت الميزانية'), findsOneWidget);
    expect(find.text('تقريرك الأسبوعي'), findsNothing);
  });
}
