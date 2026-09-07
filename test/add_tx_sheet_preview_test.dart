/// Preview حقيقي لورقة إضافة العملية.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baytna/core/theme/app_theme.dart';
import 'package:baytna/core/widgets/spatial_backdrop.dart';
import 'package:baytna/features/transactions/add_tx_sheet.dart';
import 'package:baytna/data/models/models.dart';

const _previewCategories = [
  AddTransactionCategory(
    id: 'preview-rent',
    label: 'إيجار',
    type: TxType.expense,
    icon: Icons.home_outlined,
  ),
  AddTransactionCategory(
    id: 'preview-bills',
    label: 'فواتير',
    type: TxType.expense,
    icon: Icons.lightbulb_outline,
  ),
  AddTransactionCategory(
    id: 'preview-grocery',
    label: 'بقالة',
    type: TxType.expense,
    icon: Icons.shopping_cart_outlined,
  ),
  AddTransactionCategory(
    id: 'preview-food',
    label: 'مأكولات',
    type: TxType.expense,
    icon: Icons.restaurant_outlined,
  ),
  AddTransactionCategory(
    id: 'preview-salary',
    label: 'راتب',
    type: TxType.income,
    icon: Icons.payments_outlined,
  ),
];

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

  testWidgets('preview add transaction sheet', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: RepaintBoundary(
          key: const ValueKey('add-sheet-preview'),
          child: Scaffold(
            body: SpatialBackdrop(
              child: Stack(
                children: [
                  const Positioned.fill(child: SizedBox.expand(),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      width: 390,
                      child: AddTransactionSheet(
                        workspaceName: 'بيتنا',
                        categories: _previewCategories,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await expectLater(
      find.byKey(const ValueKey('add-sheet-preview')),
      matchesGoldenFile('golden/add_transaction_sheet.png'),
    );

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -430),
    );
    await tester.pump();
    await expectLater(
      find.byKey(const ValueKey('add-sheet-preview')),
      matchesGoldenFile('golden/add_transaction_sheet_scrolled.png'),
    );
  });

  testWidgets('submits selected amount and category id', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    AddTransactionDraft? captured;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AddTransactionSheet(
            workspaceName: 'بيتنا',
            categories: _previewCategories,
            onSubmit: (draft) async => captured = draft,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('4'));
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('entered-amount')).data,
      '4',
    );
    await tester.ensureVisible(find.text('فواتير'));
    await tester.tap(find.text('فواتير'));
    await tester.pump();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -600),
    );
    await tester.pump();
    await tester.ensureVisible(find.text('إضافة'));
    await tester.tap(find.text('إضافة'));
    await tester.pump();

    expect(captured?.amount, 4);
    expect(captured?.category, 'فواتير');
    expect(captured?.categoryId, 'preview-bills');
  });
}
