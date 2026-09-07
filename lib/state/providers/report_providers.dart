/// Providers للتقارير — SUM أسبوعي/شهري + مقارنة + top categories
library;

import 'package:flutter/material.dart';
import '../../core/l10n/app_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/supabase_client.dart';
import 'workspace_providers.dart';

class ReportSummary {
  final double expenseTry;
  final double incomeTry;
  final double expenseUsd;
  final double incomeUsd;
  final double prevExpenseTry;
  final double prevIncomeTry;
  final Map<String, double> topCategories; // name -> total
  final DateTime periodStart;
  final DateTime periodEnd;
  const ReportSummary({
    required this.expenseTry,
    required this.incomeTry,
    required this.expenseUsd,
    required this.incomeUsd,
    required this.prevExpenseTry,
    required this.prevIncomeTry,
    required this.topCategories,
    required this.periodStart,
    required this.periodEnd,
  });
  double get netTry => incomeTry - expenseTry;
  double get savedTry => incomeTry > expenseTry ? incomeTry - expenseTry : 0;
  double get maxCategoryAmount => topCategories.isEmpty
      ? 1
      : topCategories.values.reduce((a, b) => a > b ? a : b);
}

DateTime _weekStart(DateTime d) {
  final today = DateUtils.dateOnly(d);
  return today.subtract(Duration(days: today.weekday - DateTime.monday));
}

Future<ReportSummary> _fetchReport({
  required String workspaceId,
  required DateTime currentStart,
  required DateTime currentEnd,
  required DateTime prevStart,
  required DateTime prevEnd,
}) async {
  // current period rows
  final curRows = await supabase
      .from('transactions')
      .select('amount, type, currency, category_id, categories(name)')
      .eq('workspace_id', workspaceId)
      .gte('created_at', currentStart.toIso8601String())
      .lt('created_at', currentEnd.toIso8601String())
      .limit(500);
  final prevRows = await supabase
      .from('transactions')
      .select('amount, type, currency')
      .eq('workspace_id', workspaceId)
      .gte('created_at', prevStart.toIso8601String())
      .lt('created_at', prevEnd.toIso8601String())
      .limit(500);

  double expTry = 0;
  double incTry = 0;
  double expUsd = 0;
  double incUsd = 0;
  final cats = <String, double>{};
  for (final raw in (curRows as List)) {
    final m = Map<String, dynamic>.from(raw as Map);
    final amt = (m['amount'] as num).toDouble();
    final type = m['type'] as String;
    final cur = m['currency'] as String;
    final isIncome = type == 'income';
    if (cur == 'USD') {
      if (isIncome) {
        incUsd += amt;
      } else {
        expUsd += amt;
      }
    } else {
      if (isIncome) {
        incTry += amt;
      } else {
        expTry += amt;
      }
    }
    final catName =
        (m['categories'] is Map
            ? (m['categories'] as Map)['name'] as String?
            : null) ??
        trFor('ar','uncategorized');
    cats[catName] = (cats[catName] ?? 0) + amt;
  }
  final sortedCats = Map.fromEntries(
    (cats.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(5),
  );

  double prevExpTry = 0;
  double prevIncTry = 0;
  for (final raw in (prevRows as List)) {
    final m = Map<String, dynamic>.from(raw as Map);
    final amt = (m['amount'] as num).toDouble();
    final type = m['type'] as String;
    final cur = m['currency'] as String;
    if (cur != 'USD' && type == 'expense') {
      prevExpTry += amt;
    }
    if (cur != 'USD' && type == 'income') {
      prevIncTry += amt;
    }
  }

  return ReportSummary(
    expenseTry: expTry,
    incomeTry: incTry,
    expenseUsd: expUsd,
    incomeUsd: incUsd,
    prevExpenseTry: prevExpTry,
    prevIncomeTry: prevIncTry,
    topCategories: sortedCats,
    periodStart: currentStart,
    periodEnd: currentEnd,
  );
}

final weeklyReportProvider = FutureProvider<ReportSummary>((ref) async {
  final wsId = ref.watch(selectedWorkspaceIdProvider);
  if (wsId == null) {
    throw Exception('no workspace');
  }
  final now = DateTime.now();
  final curStart = _weekStart(now);
  final curEnd = curStart.add(const Duration(days: 7));
  final prevStart = curStart.subtract(const Duration(days: 7));
  final prevEnd = curStart;
  return _fetchReport(
    workspaceId: wsId,
    currentStart: curStart,
    currentEnd: curEnd,
    prevStart: prevStart,
    prevEnd: prevEnd,
  );
});

final monthlyReportProvider = FutureProvider<ReportSummary>((ref) async {
  final wsId = ref.watch(selectedWorkspaceIdProvider);
  if (wsId == null) {
    throw Exception('no workspace');
  }
  final now = DateTime.now();
  final curStart = DateTime(now.year, now.month);
  final curEnd = DateTime(now.year, now.month + 1);
  final prevStart = DateTime(now.year, now.month - 1);
  final prevEnd = curStart;
  return _fetchReport(
    workspaceId: wsId,
    currentStart: curStart,
    currentEnd: curEnd,
    prevStart: prevStart,
    prevEnd: prevEnd,
  );
});