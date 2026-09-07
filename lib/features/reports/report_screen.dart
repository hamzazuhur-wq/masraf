/// شاشة التقرير — أسبوعي/شهري: صرف/دخل/وفرت + مقارنة + أكثر التصنيفات
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../../core/l10n/app_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/spatial_backdrop.dart';
import '../../state/providers/report_providers.dart';
import '../../state/providers/workspace_providers.dart';

class ReportScreen extends ConsumerWidget {
  final String period; // weekly | monthly
  ReportScreen({super.key, required this.period});

  bool get isWeekly => period == 'weekly';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ws = ref.watch(selectedWorkspaceProvider).valueOrNull;
    final reportAsync = isWeekly
        ? ref.watch(weeklyReportProvider)
        : ref.watch(monthlyReportProvider);
    final title = isWeekly ? context.tr('report_weekly') : context.tr('report_monthly');

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: SpatialBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              AppTopBar(
                              title: ws == null ? title : '${ws.name} · $title',
                              showBack: true,
                              onProfile: () => context.push('/profile'),
                            ),
              Expanded(
                child: reportAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: AppTokens.inkOf(context)),
                  ),
                  error: (e, _) => _ReportMessage(
                    icon: Icons.cloud_off_outlined,
                    title: context.tr('err_load_report'),
                    body: '$e',
                    onRetry: () => isWeekly
                        ? ref.invalidate(weeklyReportProvider)
                        : ref.invalidate(monthlyReportProvider),
                  ),
                  data: (r) {
                    if (ws == null) {
                      return _ReportMessage(
                        icon: Icons.workspaces_outlined,
                        title: context.tr('select_workspace_first'),
                        body: context.tr('auto_042'),
                      );
                    }
                    return _ReportBody(report: r, isWeekly: isWeekly);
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

class _ReportBody extends StatelessWidget {
  final ReportSummary report;
  final bool isWeekly;
  _ReportBody({required this.report, required this.isWeekly});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'ar');
    final range =
        '${DateFormat('dd/MM').format(report.periodStart)} – ${DateFormat('dd/MM/yyyy').format(report.periodEnd.subtract(Duration(days: 1)))}';
    final net = report.netTry;
    final saved = report.savedTry;
    final prevExp = report.prevExpenseTry;
    final expDiff = prevExp == 0
        ? null
        : ((report.expenseTry - prevExp) / prevExp * 100);

    return RefreshIndicator(
      color: AppTokens.inkOf(context),
      onRefresh: () async {},
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(isWeekly ? context.tr('auto_043') : context.tr('auto_044'), style: AppTokens.h1),
          SizedBox(height: 4),
          Text(
            range,
            style: AppTokens.caption.copyWith(color: AppTokens.inkSoftOf(context)),
          ),
          SizedBox(height: 12),
          // 3 cards: صرف / دخل / وفرت
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  label: context.tr('filter_expense'),
                  value: '${fmt.format(report.expenseTry)} ₺',
                  sub: report.expenseUsd > 0
                      ? '+ ${fmt.format(report.expenseUsd)} \$'
                      : null,
                  icon: Icons.arrow_upward_rounded,
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _KpiCard(
                  label: context.tr('filter_income'),
                  value: '${fmt.format(report.incomeTry)} ₺',
                  sub: report.incomeUsd > 0
                      ? '+ ${fmt.format(report.incomeUsd)} \$'
                      : null,
                  icon: Icons.arrow_downward_rounded,
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _KpiCard(
                  label: context.tr('auto_045'),
                  value: '${fmt.format(saved)} ₺',
                  sub: net < 0
                      ? context.tr('report_deficit', {'amount': fmt.format(-net)})
                      : context.tr('report_net', {'amount': fmt.format(net)}),
                  icon: Icons.savings_outlined,
                  highlight: saved > 0,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          // مقارنة
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.compare_arrows_rounded,
                      size: 18,
                      color: AppTokens.inkSoftOf(context),
                    ),
                    SizedBox(width: 6),
                    Text(
                      '${context.tr('compare_with')} ${isWeekly ? context.tr('last_week') : context.tr('last_month')}',
                      style: AppTokens.body.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                _CompareRow(
                  label: context.tr('filter_expense'),
                  current: report.expenseTry,
                  previous: prevExp,
                  diffPercent: expDiff,
                ),
                SizedBox(height: 6),
                _CompareRow(
                  label: context.tr('filter_income'),
                  current: report.incomeTry,
                  previous: report.prevIncomeTry,
                  diffPercent: report.prevIncomeTry == 0
                      ? null
                      : (report.incomeTry - report.prevIncomeTry) /
                            report.prevIncomeTry *
                            100,
                  invertColor: true,
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          if (report.topCategories.isNotEmpty) ...[
            _ReportDonut(categories: report.topCategories),
            SizedBox(height: 12),
          ],
          Text(context.tr('top_categories'), style: AppTokens.h1),
          SizedBox(height: 6),
          if (report.topCategories.isEmpty)
            _ReportMessage(
              icon: Icons.bar_chart_outlined,
              title: context.tr('no_data'),
              body: context.tr('auto_046'),
            )
          else
            ...report.topCategories.entries.map(
              (e) => _CatRow(
                name: e.key,
                amount: e.value,
                maxAmount: report.maxCategoryAmount,
              ),
            ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final IconData icon;
  final bool highlight;
  _KpiCard({
    required this.label,
    required this.value,
    this.sub,
    required this.icon,
    this.highlight = false,
  });
  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: highlight ? AppTokens.inkOf(context) : AppTokens.inkSoftOf(context),
              ),
              SizedBox(width: 4),
              Text(
                label,
                style: AppTokens.caption.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          SizedBox(height: 6),
          Text(
            value,
            style: AppTokens.body.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          if (sub != null) ...[
            SizedBox(height: 2),
            Text(
              sub!,
              style: AppTokens.caption.copyWith(color: AppTokens.inkSoftOf(context)),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  final String label;
  final double current;
  final double previous;
  final double? diffPercent;
  final bool invertColor;
  _CompareRow({
    required this.label,
    required this.current,
    required this.previous,
    this.diffPercent,
    this.invertColor = false,
  });
  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'ar');
    final diff = diffPercent;
    final isUp = diff != null && diff > 0;
    final color = diff == null
        ? AppTokens.inkSoftOf(context)
        : (invertColor
              ? (isUp ? Colors.green.shade700 : AppTokens.inkOf(context))
              : (isUp ? AppTokens.inkOf(context) : Colors.green.shade700));
    return Row(
      children: [
        Expanded(child: Text(label, style: AppTokens.body)),
        Text(
          '${fmt.format(current)} ₺',
          style: AppTokens.body.copyWith(fontWeight: FontWeight.w700),
        ),
        SizedBox(width: 8),
        Text(
          context.tr('report_prev', {'amount': fmt.format(previous)}),
          style: AppTokens.caption.copyWith(color: AppTokens.inkSoftOf(context)),
        ),
        if (diff != null) ...[
          SizedBox(width: 6),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${diff > 0 ? '+' : ''}${diff.toStringAsFixed(0)}%',
              style: AppTokens.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ReportDonut extends StatelessWidget {
  final Map<String, double> categories;
  _ReportDonut({required this.categories});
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('category_distribution'),
            style: AppTokens.body.copyWith(fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 12),
          SizedBox(
            height: 150,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 38,
                sections: [
                  for (int i = 0; i < entries.length; i++)
                    PieChartSectionData(
                      value: entries[i].value,
                      color: shades[i % shades.length],
                      radius: 26,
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
        ],
      ),
    );
  }
}

class _CatRow extends StatelessWidget {
  final String name;
  final double amount;
  final double maxAmount;
  _CatRow({
    required this.name,
    required this.amount,
    required this.maxAmount,
  });
  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'ar');
    final pct = (amount / maxAmount).clamp(0.0, 1.0);
    return GlassCard(
      margin: EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTokens.body.copyWith(fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 6,
                    backgroundColor: AppTokens.hairlineOf(context),
                    valueColor: AlwaysStoppedAnimation(AppTokens.inkOf(context)),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          Text(
            '${fmt.format(amount)} ₺',
            style: AppTokens.caption.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _ReportMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onRetry;
  _ReportMessage({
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
            Icon(icon, size: 36, color: AppTokens.inkSoftOf(context)),
            SizedBox(height: 10),
            Text(
              title,
              style: AppTokens.body.copyWith(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 6),
            Text(body, style: AppTokens.caption, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              SizedBox(height: 12),
              FilledButton(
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