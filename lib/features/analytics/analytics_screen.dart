/// شاشة التحليل — إجماليات وتوزيع التصنيفات وفق الفلاتر الحالية.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../core/theme/tokens.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/spatial_backdrop.dart';
import '../../data/models/models.dart';
import '../../state/providers/notification_providers.dart';
import '../../state/providers/operations_providers.dart';
import '../../state/providers/workspace_providers.dart';
import '../transactions/add_tx_sheet.dart';

enum _AnalyticsTypeFilter { all, expense, income }

enum _AnalyticsDateFilter { all, today, thisWeek, lastWeek, thisMonth }

const String _allAnalyticsCategories = '__all_analytics_categories__';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  _AnalyticsTypeFilter _typeFilter = _AnalyticsTypeFilter.all;
  _AnalyticsDateFilter _dateFilter = _AnalyticsDateFilter.all;
  String? _categoryFilter;

  List<OperationRecord> _filtered(List<OperationRecord> records) {
    final today = DateUtils.dateOnly(DateTime.now());
    final thisWeekStart = today.subtract(
      Duration(days: today.weekday - DateTime.monday),
    );
    final lastWeekStart = thisWeekStart.subtract(Duration(days: 7));
    final thisMonthStart = DateTime(today.year, today.month);

    return records.where((record) {
      final transaction = record.transaction;
      final matchesType = switch (_typeFilter) {
        _AnalyticsTypeFilter.all => true,
        _AnalyticsTypeFilter.expense => transaction.type == TxType.expense,
        _AnalyticsTypeFilter.income => transaction.type == TxType.income,
      };
      final date = DateUtils.dateOnly(transaction.createdAt.toLocal());
      final matchesDate = switch (_dateFilter) {
        _AnalyticsDateFilter.all => true,
        _AnalyticsDateFilter.today => date == today,
        _AnalyticsDateFilter.thisWeek =>
          !date.isBefore(thisWeekStart) &&
              date.isBefore(thisWeekStart.add(Duration(days: 7))),
        _AnalyticsDateFilter.lastWeek =>
          !date.isBefore(lastWeekStart) && date.isBefore(thisWeekStart),
        _AnalyticsDateFilter.thisMonth => !date.isBefore(thisMonthStart),
      };
      final category = record.categoryName ?? context.tr('uncategorized');
      final matchesCategory =
          _categoryFilter == null || category == _categoryFilter;
      return matchesType && matchesDate && matchesCategory;
    }).toList();
  }

  List<String> _categoryOptions(List<OperationRecord> records) {
    // يظهر فقط تصنيفات النوع المختار (صرف/دخل) — حتى ما يلخبط المستخدم
    final filtered = switch (_typeFilter) {
      _AnalyticsTypeFilter.all => records,
      _AnalyticsTypeFilter.expense => records.where((r) => r.transaction.type == TxType.expense).toList(),
      _AnalyticsTypeFilter.income => records.where((r) => r.transaction.type == TxType.income).toList(),
    };
    final categories = filtered.map((record) => record.categoryName ?? context.tr('uncategorized')).toSet().toList()..sort();
    return [_allAnalyticsCategories, ...categories];
  }

  @override
  Widget build(BuildContext context) {
    final workspace = ref.watch(selectedWorkspaceProvider).valueOrNull;
    final operations = ref.watch(operationsProvider);

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: SpatialBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              AppTopBar(
                title: workspace?.name ?? context.tr('nav_analytics'),
                onBell: () => context.push('/notifications'),
                unreadCount: ref.watch(unreadNotificationsCountProvider),
                onProfile: () => context.push('/profile'),
              ),
              Expanded(
                child: operations.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: AppTokens.inkOf(context)),
                  ),
                  error: (error, _) => _AnalyticsMessage(
                    icon: Icons.cloud_off_outlined,
                    title: context.tr('err_load_analytics'),
                    body: '$error',
                    onRetry: () => ref.invalidate(operationsProvider),
                  ),
                  data: (records) {
                    if (workspace == null) {
                      return _AnalyticsMessage(
                        icon: Icons.workspaces_outlined,
                        title: context.tr('select_workspace_first'),
                        body: context.tr('select_workspace_analytics'),
                      );
                    }
                    return _AnalyticsBody(
                      records: _filtered(records),
                      totalCount: records.length,
                      typeFilter: _typeFilter,
                      dateFilter: _dateFilter,
                      categoryFilter: _categoryFilter,
                      categoryOptions: _categoryOptions(records),
                      onTypeChanged: (value) {
                        final allowed = switch (value) {
                          _AnalyticsTypeFilter.all => records.map((r) => r.categoryName ?? context.tr('uncategorized')).toSet(),
                          _AnalyticsTypeFilter.expense => records.where((r) => r.transaction.type == TxType.expense).map((r) => r.categoryName ?? context.tr('uncategorized')).toSet(),
                          _AnalyticsTypeFilter.income => records.where((r) => r.transaction.type == TxType.income).map((r) => r.categoryName ?? context.tr('uncategorized')).toSet(),
                        };
                        setState(() {
                          _typeFilter = value;
                          if (_categoryFilter != null && !allowed.contains(_categoryFilter)) {
                            _categoryFilter = null;
                          }
                        });
                      },
                      onDateChanged: (value) =>
                          setState(() => _dateFilter = value),
                      onCategoryChanged: (value) =>
                          setState(() => _categoryFilter = value),
                      onRefresh: () async {
                        ref.invalidate(operationsProvider);
                        await ref.read(operationsProvider.future);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnalyticsBody extends StatelessWidget {
  final List<OperationRecord> records;
  final int totalCount;
  final _AnalyticsTypeFilter typeFilter;
  final _AnalyticsDateFilter dateFilter;
  final String? categoryFilter;
  final List<String> categoryOptions;
  final ValueChanged<_AnalyticsTypeFilter> onTypeChanged;
  final ValueChanged<_AnalyticsDateFilter> onDateChanged;
  final ValueChanged<String?> onCategoryChanged;
  final Future<void> Function() onRefresh;

  _AnalyticsBody({
    required this.records,
    required this.totalCount,
    required this.typeFilter,
    required this.dateFilter,
    required this.categoryFilter,
    required this.categoryOptions,
    required this.onTypeChanged,
    required this.onDateChanged,
    required this.onCategoryChanged,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final totals = _AnalyticsTotals.from(context, records);
    return RefreshIndicator(
      color: AppTokens.inkOf(context),
      onRefresh: onRefresh,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
                  Row(
                    children: [
                      Expanded(child: Text(context.tr('analytics_summary'), style: AppTokens.h1)),
                      Text(
                        context.tr('records_count_detail', {'count': records.length.toString(), 'total': totalCount.toString()}),
                        style: AppTokens.caption,
                      ),
                    ],
                  ).animate(delay: 0.ms).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0, duration: 300.ms, curve: Curves.easeOutCubic),
                  SizedBox(height: 10).animate(delay: 80.ms).fadeIn(duration: 300.ms),
                  _AnalyticsTypeBar(selected: typeFilter, onChanged: onTypeChanged)
                      .animate(delay: 160.ms).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0, duration: 300.ms, curve: Curves.easeOutCubic),
                  SizedBox(height: 8).animate(delay: 240.ms).fadeIn(duration: 300.ms),
                  _AnalyticsDetailFilters(
                    dateFilter: dateFilter,
                    categoryFilter: categoryFilter,
                    categoryOptions: categoryOptions,
                    onDateChanged: onDateChanged,
                    onCategoryChanged: onCategoryChanged,
                  ).animate(delay: 320.ms).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0, duration: 300.ms, curve: Curves.easeOutCubic),
                  SizedBox(height: 14).animate(delay: 400.ms).fadeIn(duration: 300.ms),
                  _TotalsCard(totals: totals).animate(delay: 400.ms).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0, duration: 300.ms, curve: Curves.easeOutCubic),
                  SizedBox(height: 16).animate(delay: 480.ms).fadeIn(duration: 300.ms),
                  if (totals.categories.isNotEmpty) ...[
                    _DonutCard(categories: totals.categories).animate(delay: 480.ms).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0, duration: 300.ms, curve: Curves.easeOutCubic),
                    SizedBox(height: 12).animate(delay: 560.ms).fadeIn(duration: 300.ms),
                    _WeeklyBars(records: records).animate(delay: 560.ms).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0, duration: 300.ms, curve: Curves.easeOutCubic),
                    SizedBox(height: 16).animate(delay: 640.ms).fadeIn(duration: 300.ms),
                  ],
                  Text(context.tr('top_categories'), style: AppTokens.h1).animate(delay: 640.ms).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0, duration: 300.ms, curve: Curves.easeOutCubic),
                  SizedBox(height: 6).animate(delay: 720.ms).fadeIn(duration: 300.ms),
                  if (totals.categories.isEmpty)
                    _AnalyticsMessage(
                      icon: Icons.bar_chart_outlined,
                      title: context.tr('no_data_filter'),
                      body: context.tr('change_filter_hint'),
                    ).animate(delay: 720.ms).fadeIn(duration: 300.ms)
                  else
                    ...totals.categories.entries.toList().asMap().entries.map(
                      (e) => _CategorySummary(
                        name: e.value.key,
                        amount: e.value.value,
                        maximum: totals.maxCategoryAmount,
                      ).animate(delay: Duration(milliseconds: 720 + (e.key * 60).toInt())).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0, duration: 300.ms, curve: Curves.easeOutCubic),
                    ),
                ],
      ),
    );
  }
}

class _AnalyticsTypeBar extends StatelessWidget {
  final _AnalyticsTypeFilter selected;
  final ValueChanged<_AnalyticsTypeFilter> onChanged;

  _AnalyticsTypeBar({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _AnalyticsFilterItem(
            label: context.tr('filter_all'),
            icon: Icons.receipt_long_outlined,
            selected: selected == _AnalyticsTypeFilter.all,
            onTap: () => onChanged(_AnalyticsTypeFilter.all),
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _AnalyticsFilterItem(
            label: context.tr('filter_expense'),
            icon: Icons.arrow_upward_rounded,
            selected: selected == _AnalyticsTypeFilter.expense,
            onTap: () => onChanged(_AnalyticsTypeFilter.expense),
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _AnalyticsFilterItem(
            label: context.tr('income_short'),
            icon: Icons.arrow_downward_rounded,
            selected: selected == _AnalyticsTypeFilter.income,
            onTap: () => onChanged(_AnalyticsTypeFilter.income),
          ),
        ),
      ],
    );
  }
}

class _AnalyticsFilterItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  _AnalyticsFilterItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.rField),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppTokens.inkOf(context) : AppTokens.glassFillOf(context),
            borderRadius: BorderRadius.circular(AppTokens.rField),
            border: Border.all(
              color: selected ? AppTokens.inkOf(context) : AppTokens.hairlineOf(context),
            ),
            boxShadow: AppTokens.compactShadow,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? AppTokens.bgOf(context) : AppTokens.inkSoftOf(context),
              ),
              SizedBox(width: 5),
              Text(
                label,
                style: AppTokens.caption.copyWith(
                  color: selected ? AppTokens.bgOf(context) : AppTokens.inkOf(context),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnalyticsDetailFilters extends StatelessWidget {
  final _AnalyticsDateFilter dateFilter;
  final String? categoryFilter;
  final List<String> categoryOptions;
  final ValueChanged<_AnalyticsDateFilter> onDateChanged;
  final ValueChanged<String?> onCategoryChanged;

  _AnalyticsDetailFilters({
    required this.dateFilter,
    required this.categoryFilter,
    required this.categoryOptions,
    required this.onDateChanged,
    required this.onCategoryChanged,
  });

  String _dateLabel(BuildContext context, _AnalyticsDateFilter filter) {
    return switch (filter) {
      _AnalyticsDateFilter.all => context.tr('all_time'),
      _AnalyticsDateFilter.today => context.tr('today'),
      _AnalyticsDateFilter.thisWeek => context.tr('this_week'),
      _AnalyticsDateFilter.lastWeek => context.tr('last_week'),
      _AnalyticsDateFilter.thisMonth => context.tr('this_month'),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _AnalyticsSelect<String>(
            icon: Icons.calendar_month_outlined,
            value: dateFilter.name,
            items: _AnalyticsDateFilter.values
                .map(
                  (filter) => DropdownMenuItem<String>(
                    value: filter.name,
                    child: Text(
                      _dateLabel(context, filter),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              onDateChanged(
                _AnalyticsDateFilter.values.firstWhere(
                  (filter) => filter.name == value,
                ),
              );
            },
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _AnalyticsSelect<String>(
            icon: Icons.category_outlined,
            value: categoryFilter ?? _allAnalyticsCategories,
            items: categoryOptions
                .map(
                  (category) => DropdownMenuItem<String>(
                    value: category,
                    child: Text(
                      category == _allAnalyticsCategories
                          ? context.tr('all_categories')
                          : category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) => onCategoryChanged(
              value == _allAnalyticsCategories ? null : value,
            ),
          ),
        ),
      ],
    );
  }
}

class _AnalyticsSelect<T> extends StatelessWidget {
  final IconData icon;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  _AnalyticsSelect({
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: EdgeInsetsDirectional.only(start: 10, end: 4),
        decoration: BoxDecoration(
          color: AppTokens.glassFillOf(context),
          borderRadius: BorderRadius.circular(AppTokens.rField),
          border: Border.all(color: AppTokens.hairlineOf(context)),
          boxShadow: AppTokens.compactShadow,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppTokens.inkSoftOf(context)),
            SizedBox(width: 4),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<T>(
                  value: value,
                  isExpanded: true,
                  icon: Icon(Icons.expand_more, color: AppTokens.inkSoftOf(context)),
                  style: AppTokens.caption.copyWith(
                    color: AppTokens.inkOf(context),
                    fontWeight: FontWeight.w700,
                  ),
                  items: items,
                  onChanged: onChanged,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsTotals {
  final double expenseTry;
  final double incomeTry;
  final double expenseUsd;
  final double incomeUsd;
  final Map<String, double> categories;

  _AnalyticsTotals({
    required this.expenseTry,
    required this.incomeTry,
    required this.expenseUsd,
    required this.incomeUsd,
    required this.categories,
  });

  factory _AnalyticsTotals.from(BuildContext context, List<OperationRecord> records) {
    var expenseTry = 0.0;
    var incomeTry = 0.0;
    var expenseUsd = 0.0;
    var incomeUsd = 0.0;
    final categories = <String, double>{};

    for (final record in records) {
      final transaction = record.transaction;
      final amount = transaction.amount;
      final isIncome = transaction.type == TxType.income;
      if (transaction.currency == Currency.usd) {
        if (isIncome) {
          incomeUsd += amount;
        } else {
          expenseUsd += amount;
        }
      } else if (isIncome) {
        incomeTry += amount;
      } else {
        expenseTry += amount;
      }

      final category = record.categoryName ?? context.tr('uncategorized');
      categories[category] = (categories[category] ?? 0) + amount;
    }

    final sorted = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return _AnalyticsTotals(
      expenseTry: expenseTry,
      incomeTry: incomeTry,
      expenseUsd: expenseUsd,
      incomeUsd: incomeUsd,
      categories: Map.fromEntries(sorted),
    );
  }

  double get balanceTry => incomeTry - expenseTry;
  double get balanceUsd => incomeUsd - expenseUsd;
  double get maxCategoryAmount => categories.values.firstOrNull ?? 0;
}

class _TotalsCard extends StatelessWidget {
  final _AnalyticsTotals totals;

  _TotalsCard({required this.totals});

  String _money(double value, String currency) {
    final formatted = NumberFormat('#,##0', 'tr_TR').format(value);
    return currency == 'USD' ? '\$$formatted' : '₺$formatted';
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      strong: true,
      raised: true,
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('net_balance'), style: AppTokens.caption),
          SizedBox(height: 4),
          Text(_money(totals.balanceTry, 'TRY'), style: AppTokens.display),
          if (totals.balanceUsd != 0) ...[
            SizedBox(height: 2),
            Text(_money(totals.balanceUsd, 'USD'), style: AppTokens.h1),
          ],
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _TotalMetric(
                  label: context.tr('analytics_total_expense'),
                  value: _money(totals.expenseTry, 'TRY'),
                  icon: Icons.arrow_upward_rounded,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _TotalMetric(
                  label: context.tr('analytics_total_income'),
                  value: _money(totals.incomeTry, 'TRY'),
                  icon: Icons.arrow_downward_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TotalMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  _TotalMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTokens.glassFillOf(context),
        borderRadius: BorderRadius.circular(AppTokens.rField),
        border: Border.all(color: AppTokens.hairlineOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTokens.inkSoftOf(context)),
          SizedBox(height: 4),
          Text(label, style: AppTokens.caption),
          SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: AppTokens.body.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySummary extends StatelessWidget {
  final String name;
  final double amount;
  final double maximum;

  _CategorySummary({
    required this.name,
    required this.amount,
    required this.maximum,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = maximum == 0 ? 0.0 : amount / maximum;
    final formatted = NumberFormat('#,##0', 'tr_TR').format(amount);
    return GlassCard(
      margin: EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTokens.glassFillOf(context, strong: true),
              border: Border.all(color: AppTokens.glassBorderOf(context)),
            ),
            child: Icon(iconForCategory(name), size: 20, color: AppTokens.inkOf(context)),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(name, style: AppTokens.body)),
                    Text('₺$formatted', style: AppTokens.body),
                  ],
                ),
                SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTokens.rCircle),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    backgroundColor: AppTokens.fillTrack,
                    color: AppTokens.inkOf(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutCard extends StatelessWidget {
  final Map<String, double> categories;
  _DonutCard({required this.categories});

  @override
  Widget build(BuildContext context) {
    final entries = categories.entries.take(6).toList();
    final total = entries.fold<double>(0, (s, e) => s + e.value);
    final shades = [
      AppTokens.inkOf(context),
      AppTokens.inkOf(context).withValues(alpha: 0.78),
      AppTokens.inkOf(context).withValues(alpha: 0.58),
      AppTokens.inkOf(context).withValues(alpha: 0.42),
      AppTokens.inkOf(context).withValues(alpha: 0.28),
      AppTokens.inkSoftOf(context),
    ];
    return GlassCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('category_distribution'), style: AppTokens.h1),
          SizedBox(height: 12),
          SizedBox(
            height: 160,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 42,
                sections: [
                  for (int i = 0; i < entries.length; i++)
                    PieChartSectionData(
                      value: entries[i].value,
                      color: shades[i % shades.length],
                      radius: 28,
                      title: total == 0
                          ? ''
                          : '${((entries[i].value / total) * 100).round()}%',
                      titleStyle: AppTokens.caption.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              for (int i = 0; i < entries.length; i++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: shades[i % shades.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 4),
                    Text(
                      entries[i].key,
                      style: AppTokens.caption.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyBars extends StatelessWidget {
  final List<OperationRecord> records;
  _WeeklyBars({required this.records});

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));
    final map = {for (final d in days) d: 0.0};
    for (final r in records) {
      if (r.transaction.type != TxType.expense) continue;
      final d = DateUtils.dateOnly(r.transaction.createdAt.toLocal());
      if (map.containsKey(d)) {
        map[d] = (map[d] ?? 0) + r.transaction.amount;
      }
    }
    final maxY = (map.values.isEmpty
        ? 0
        : map.values.reduce((a, b) => a > b ? a : b));
    final displayMax = maxY == 0 ? 10.0 : maxY * 1.2;
    return GlassCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('analytics_last7'), style: AppTokens.h1),
          SizedBox(height: 12),
          SizedBox(
            height: 140,
            child: BarChart(
              BarChartData(
                maxY: displayMax,
                barGroups: [
                  for (int i = 0; i < days.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: map[days[i]] ?? 0,
                          color: AppTokens.inkOf(context),
                          width: 14,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                ],
                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= days.length) {
                          return SizedBox();
                        }
                        final d = days[idx];
                        return Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            DateFormat('E').format(d),
                            style: AppTokens.caption.copyWith(fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalyticsMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onRetry;

  _AnalyticsMessage({
    required this.icon,
    required this.title,
    required this.body,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassCard(
        margin: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: AppTokens.inkSoftOf(context)),
            SizedBox(height: 10),
            Text(title, style: AppTokens.h1, textAlign: TextAlign.center),
            SizedBox(height: 8),
            Text(body, style: AppTokens.body, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              SizedBox(height: 14),
              TextButton(
                onPressed: onRetry,
                child: Text(context.tr('retry')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}