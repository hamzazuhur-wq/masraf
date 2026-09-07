/// بيانات ملخص الرئيسية للمساحة المختارة.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/supabase_client.dart';
import '../../data/local/cache_service.dart';
import 'workspace_providers.dart';

class HomeTransaction {
  final String id;
  final String workspaceId;
  final String? categoryId;
  final String type;
  final double amount;
  final String currency;
  final String? note;
  final String? attachment;
  final String? categoryName;
  final String? categoryIcon;
  final DateTime createdAt;

  const HomeTransaction({
    required this.id,
    required this.workspaceId,
    this.categoryId,
    required this.type,
    required this.amount,
    required this.currency,
    this.note,
    this.attachment,
    this.categoryName,
    this.categoryIcon,
    required this.createdAt,
  });

  bool get isIncome => type == 'income';
}

class HomeSummary {
  final double incomeTry;
  final double expenseTry;
  final double incomeUsd;
  final double expenseUsd;
  final List<HomeTransaction> recent;

  const HomeSummary({
    this.incomeTry = 0,
    this.expenseTry = 0,
    this.incomeUsd = 0,
    this.expenseUsd = 0,
    this.recent = const [],
  });

  double get balanceTry => incomeTry - expenseTry;
  double get balanceUsd => incomeUsd - expenseUsd;
}

final homeSummaryProvider = FutureProvider<HomeSummary>((ref) async {
  final workspaceId = ref.watch(selectedWorkspaceIdProvider);
  if (workspaceId == null) return const HomeSummary();

  List<dynamic> rows;
  try {
    rows =
        await supabase
                .from('transactions')
                .select('''
        id, workspace_id, category_id, type, amount, currency, note, attachment, created_at,
        categories(name, icon)
      ''')
                .eq('workspace_id', workspaceId)
                .order('created_at', ascending: false)
                .limit(1000)
            as List;
    try {
      await LocalCache.I.write(
        'home_$workspaceId',
        rows
            .cast<Map<String, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
      );
    } catch (_) {}
  } catch (_) {
    rows = await LocalCache.I.read('home_$workspaceId');
  }

  var incomeTry = 0.0;
  var expenseTry = 0.0;
  var incomeUsd = 0.0;
  var expenseUsd = 0.0;
  final recent = <HomeTransaction>[];

  for (final raw in rows) {
    final row = Map<String, dynamic>.from(raw as Map);
    final type = row['type'] as String? ?? 'expense';
    final currency = row['currency'] as String? ?? 'TRY';
    final amount = (row['amount'] as num?)?.toDouble() ?? 0;
    final category = row['categories'] is Map
        ? Map<String, dynamic>.from(row['categories'] as Map)
        : null;

    if (currency == 'USD') {
      if (type == 'income') {
        incomeUsd += amount;
      } else {
        expenseUsd += amount;
      }
    } else if (type == 'income') {
      incomeTry += amount;
    } else {
      expenseTry += amount;
    }

    recent.add(
      HomeTransaction(
        id: row['id'] as String? ?? '',
        workspaceId: row['workspace_id'] as String? ?? workspaceId,
        categoryId: row['category_id'] as String?,
        type: type,
        amount: amount,
        currency: currency,
        note: row['note'] as String?,
        attachment: row['attachment'] as String?,
        categoryName: category?['name'] as String?,
        categoryIcon: category?['icon'] as String?,
        createdAt: DateTime.parse(row['created_at'] as String),
      ),
    );
  }

  return HomeSummary(
    incomeTry: incomeTry,
    expenseTry: expenseTry,
    incomeUsd: incomeUsd,
    expenseUsd: expenseUsd,
    recent: recent.take(20).toList(),
  );
});