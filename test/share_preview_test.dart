/// اختبار مشاركة — sheet مع مرفق مجيّ من share
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:baytna/core/theme/app_theme.dart';
import 'package:baytna/data/models/models.dart';
import 'package:baytna/features/transactions/add_tx_sheet.dart';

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

List<AddTransactionCategory> _cats() => [
  AddTransactionCategory(
    id: 'cat-fawateer',
    label: 'فواتير',
    type: TxType.expense,
    icon: Icons.lightbulb_outline,
  ),
  AddTransactionCategory(
    id: 'cat-baqala',
    label: 'بقالة',
    type: TxType.expense,
    icon: Icons.shopping_cart_outlined,
  ),
];

void main() {
  setUpAll(_loadFonts);

  testWidgets('share prefill shows attachment + فواتير selected', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: Scaffold(
          body: Directionality(
            textDirection: ui.TextDirection.rtl,
            child: AddTransactionSheet(
              workspaceName: 'بيتنا',
              categories: _cats(),
              initialAttachmentPath: '/tmp/receipt_2026.jpg',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('إضافة — بيتنا'), findsOneWidget);
    // اسم الملف يظهر
    expect(find.text('receipt_2026.jpg'), findsOneWidget);
    // فواتير محددة — لونها ink (محددة) وليس glass
    expect(find.text('فواتير'), findsOneWidget);
    expect(find.textContaining('المبلغ'), findsOneWidget);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('golden/share_prefill.png'),
    );
  });

  testWidgets('attachment can be removed', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: Scaffold(
          body: Directionality(
            textDirection: ui.TextDirection.rtl,
            child: AddTransactionSheet(
              workspaceName: 'بيتنا',
              categories: _cats(),
              initialAttachmentPath: '/tmp/receipt.pdf',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('receipt.pdf'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('إزالة'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byTooltip('إزالة'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('receipt.pdf'), findsNothing);
    expect(find.text('إرفاق فاتورة (اختياري)'), findsOneWidget);
  });
}
