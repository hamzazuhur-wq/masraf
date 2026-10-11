/// شاشة العمليات — قائمة العمليات مع فلتر الصرف/الإدخال.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/l10n/app_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'attachment_viewer.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/spatial_backdrop.dart';
import '../../data/models/models.dart';
import '../../state/providers/home_providers.dart';
import '../../state/providers/notification_providers.dart';
import '../../state/providers/operations_providers.dart';
import '../../state/providers/transaction_providers.dart';
import '../../state/providers/workspace_providers.dart';
import 'add_tx_sheet.dart';

enum _OperationFilter { all, expense, income }

enum _DateFilter { all, today, thisWeek, lastWeek, thisMonth }

const _allCategoriesValue = '__all_categories__';

class OperationsScreen extends ConsumerStatefulWidget {
  const OperationsScreen({super.key});

  @override
  ConsumerState<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends ConsumerState<OperationsScreen> {
  _OperationFilter _filter = _OperationFilter.all;
  _DateFilter _dateFilter = _DateFilter.all;
  String? _categoryFilter;

  String _money(double value, Currency currency) {
    final formatted = NumberFormat('#,##0', 'tr_TR').format(value);
    return currency == Currency.usd ? '\$$formatted' : '₺$formatted';
  }

  List<OperationRecord> _filtered(List<OperationRecord> records) {
    final today = DateUtils.dateOnly(DateTime.now());
    final thisWeekStart = today.subtract(
      Duration(days: today.weekday - DateTime.monday),
    );
    final lastWeekStart = thisWeekStart.subtract(const Duration(days: 7));
    final thisMonthStart = DateTime(today.year, today.month);

    return records.where((record) {
      final type = record.transaction.type;
      final matchesType = switch (_filter) {
        _OperationFilter.all => true,
        _OperationFilter.expense => type == TxType.expense,
        _OperationFilter.income => type == TxType.income,
      };
      final date = DateUtils.dateOnly(record.transaction.createdAt.toLocal());
      final matchesDate = switch (_dateFilter) {
        _DateFilter.all => true,
        _DateFilter.today => date == today,
        _DateFilter.thisWeek =>
          !date.isBefore(thisWeekStart) &&
              date.isBefore(thisWeekStart.add(const Duration(days: 7))),
        _DateFilter.lastWeek =>
          !date.isBefore(lastWeekStart) && date.isBefore(thisWeekStart),
        _DateFilter.thisMonth => !date.isBefore(thisMonthStart),
      };
      final category = record.categoryName ?? context.tr('uncategorized');
      final matchesCategory =
          _categoryFilter == null || category == _categoryFilter;
      return matchesType && matchesDate && matchesCategory;
    }).toList();
  }

  List<String> _categoryOptions(List<OperationRecord> records) {
    final filtered = switch (_filter) {
      _OperationFilter.all => records,
      _OperationFilter.expense => records.where((r) => r.transaction.type == TxType.expense).toList(),
      _OperationFilter.income => records.where((r) => r.transaction.type == TxType.income).toList(),
    };
    final categories = filtered.map((record) => record.categoryName ?? context.tr('uncategorized')).toSet().toList()..sort();
    return [_allCategoriesValue, ...categories];
  }

  Future<void> _openEdit(OperationRecord record) async {
    final workspace = ref.read(selectedWorkspaceProvider).valueOrNull;
    if (workspace == null) return;
    try {
      final categories = await ref.read(
        workspaceCategoriesProvider(workspace.id).future,
      );
      final options = categories
          .map(
            (c) => AddTransactionCategory(
              id: c.id,
              label: c.name,
              type: c.type,
              icon: iconForCategory(c.name),
            ),
          )
          .toList();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        sheetAnimationStyle: const AnimationStyle(
          duration: Duration(milliseconds: 300),
          reverseDuration: Duration(milliseconds: 220),
        ),
        backgroundColor: Colors.transparent,
        barrierColor: AppTokens.inkOf(context).withValues(alpha: 0.35),
        builder: (_) => AddTransactionSheet(
          workspaceName: workspace.name,
          workspaceId: workspace.id,
          categories: options,
          initialType: record.transaction.type,
          initialCategory: record.categoryName,
          editingId: record.transaction.id,
          editingAmount: record.transaction.amount,
          editingCurrency: record.transaction.currency,
          editingNote: record.transaction.note,
          editingCategoryId: record.transaction.categoryId,
          initialAttachmentPath: record.transaction.attachment,
          onSubmit: (draft) async {
            await updateTransaction(
              id: record.transaction.id,
              workspaceId: workspace.id,
              categoryId: draft.categoryId!,
              type: draft.type,
              amount: draft.amount,
              currency: draft.currency,
              note: draft.note,
              attachmentFilePath: draft.attachmentPath,
              existingAttachmentUrl: record.transaction.attachment,
            );
          },
          onDelete: () async {
            await deleteTransaction(
              id: record.transaction.id,
              workspaceId: workspace.id,
            );
          },
        ),
      );
      ref.invalidate(operationsProvider);
      ref.invalidate(homeSummaryProvider);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('err_open_edit_detail', {'error': e.toString()}))),
      );
    }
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
                title: workspace?.name ?? context.tr('nav_operations'),
                onBell: () => context.push('/notifications'),
                unreadCount: ref.watch(unreadNotificationsCountProvider),
                onProfile: () => context.push('/profile'),
              ),
              Expanded(
                child: operations.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: AppTokens.inkOf(context)),
                  ),
                  error: (error, _) => _OperationsMessage(
                    icon: Icons.cloud_off_outlined,
                    title: context.tr('auto_108'),
                    body: '$error',
                    onRetry: () => ref.invalidate(operationsProvider),
                  ),
                  data: (records) {
                    if (workspace == null) {
                      return _OperationsMessage(
                        icon: Icons.workspaces_outlined,
                        title: context.tr('select_workspace_first'),
                        body: context.tr('auto_109'),
                      );
                    }
                    return _OperationsBody(
                      records: _filtered(records),
                      totalCount: records.length,
                      filter: _filter,
                      dateFilter: _dateFilter,
                      categoryFilter: _categoryFilter,
                      categoryOptions: _categoryOptions(records),
                      money: _money,
                      onFilterChanged: (filter) {
                        final allowed = switch (filter) {
                          _OperationFilter.all => records.map((r) => r.categoryName ?? context.tr('uncategorized')).toSet(),
                          _OperationFilter.expense => records.where((r) => r.transaction.type == TxType.expense).map((r) => r.categoryName ?? context.tr('uncategorized')).toSet(),
                          _OperationFilter.income => records.where((r) => r.transaction.type == TxType.income).map((r) => r.categoryName ?? context.tr('uncategorized')).toSet(),
                        };
                        setState(() {
                          _filter = filter;
                          if (_categoryFilter != null && !allowed.contains(_categoryFilter)) {
                            _categoryFilter = null;
                          }
                        });
                      },
                      onDateFilterChanged: (filter) =>
                          setState(() => _dateFilter = filter),
                      onCategoryFilterChanged: (category) =>
                          setState(() => _categoryFilter = category),
                      onEdit: _openEdit,
                      onOpenAttachment: (record) => showAttachmentViewer(
                        context,
                        record.transaction.attachment!,
                      ),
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

class _OperationsBody extends StatelessWidget {
  final List<OperationRecord> records;
  final int totalCount;
  final _OperationFilter filter;
  final _DateFilter dateFilter;
  final String? categoryFilter;
  final List<String> categoryOptions;
  final String Function(double, Currency) money;
  final ValueChanged<_OperationFilter> onFilterChanged;
  final ValueChanged<_DateFilter> onDateFilterChanged;
  final ValueChanged<String?> onCategoryFilterChanged;
  final Future<void> Function() onRefresh;
  final void Function(OperationRecord) onEdit;
  final Future<void> Function(OperationRecord) onOpenAttachment;

  _OperationsBody({
    required this.records,
    required this.totalCount,
    required this.filter,
    required this.dateFilter,
    required this.categoryFilter,
    required this.categoryOptions,
    required this.money,
    required this.onFilterChanged,
    required this.onDateFilterChanged,
    required this.onCategoryFilterChanged,
    required this.onRefresh,
    required this.onEdit,
    required this.onOpenAttachment,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppTokens.inkOf(context),
      onRefresh: onRefresh,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Row(
            children: [
              Expanded(child: Text(context.tr('auto_110'), style: AppTokens.h1)),
              Text(context.tr('tx_count', {'count': totalCount.toString()}), style: AppTokens.caption),
            ],
          ),
          SizedBox(height: 10),
          _FilterBar(selected: filter, onChanged: onFilterChanged),
          SizedBox(height: 8),
          Text(
            context.tr('auto_111'),
            style: AppTokens.caption.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 6),
          _DetailFilters(
            dateFilter: dateFilter,
            categoryFilter: categoryFilter,
            categoryOptions: categoryOptions,
            onDateFilterChanged: onDateFilterChanged,
            onCategoryFilterChanged: onCategoryFilterChanged,
          ),
          SizedBox(height: 12),
          if (records.isEmpty)
            _OperationsMessage(
              icon: Icons.receipt_long_outlined,
              title: filter == _OperationFilter.all
                  ? context.tr('auto_112')
                  : context.tr('auto_113'),
              body: filter == _OperationFilter.all
                  ? context.tr('auto_114')
                  : context.tr('auto_115'),
            )
          else
            ...records.asMap().entries.map(
              (entry) => _OperationCard(
                record: entry.value,
                money: money,
                onEdit: () => onEdit(entry.value),
                onOpenAttachment: entry.value.transaction.attachment == null
                    ? null
                    : () => onOpenAttachment(entry.value),
              )
                  .animate(delay: Duration(milliseconds: entry.key * 80))
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.05, end: 0, duration: 300.ms, curve: Curves.easeOutCubic)
                  .scale(begin: Offset(0.97, 0.97), duration: 300.ms, curve: Curves.easeOutCubic),
            ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final _OperationFilter selected;
  final ValueChanged<_OperationFilter> onChanged;

  _FilterBar({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _FilterItem(
            label: context.tr('filter_all'),
            icon: Icons.receipt_long_outlined,
            selected: selected == _OperationFilter.all,
            onTap: () => onChanged(_OperationFilter.all),
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _FilterItem(
            label: context.tr('filter_expense'),
            icon: Icons.arrow_upward_rounded,
            selected: selected == _OperationFilter.expense,
            onTap: () => onChanged(_OperationFilter.expense),
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _FilterItem(
            label: context.tr('income_short'),
            icon: Icons.arrow_downward_rounded,
            selected: selected == _OperationFilter.income,
            onTap: () => onChanged(_OperationFilter.income),
          ),
        ),
      ],
    );
  }
}

class _FilterItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  _FilterItem({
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
          duration: const Duration(milliseconds: 160),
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

class _DetailFilters extends StatelessWidget {
  final _DateFilter dateFilter;
  final String? categoryFilter;
  final List<String> categoryOptions;
  final ValueChanged<_DateFilter> onDateFilterChanged;
  final ValueChanged<String?> onCategoryFilterChanged;

  _DetailFilters({
    required this.dateFilter,
    required this.categoryFilter,
    required this.categoryOptions,
    required this.onDateFilterChanged,
    required this.onCategoryFilterChanged,
  });

  String _dateLabel(BuildContext context,_DateFilter filter) {
    return switch (filter) {
      _DateFilter.all => context.tr('all_time'),
      _DateFilter.today => context.tr('today'),
      _DateFilter.thisWeek => context.tr('this_week'),
      _DateFilter.lastWeek => context.tr('last_week'),
      _DateFilter.thisMonth => context.tr('this_month'),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SelectFilter<String>(
            icon: Icons.calendar_month_outlined,
            value: dateFilter.name,
            items: _DateFilter.values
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
              onDateFilterChanged(
                _DateFilter.values.firstWhere((filter) => filter.name == value),
              );
            },
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _SelectFilter<String>(
            icon: Icons.category_outlined,
            value: categoryFilter ?? _allCategoriesValue,
            items: categoryOptions
                .map(
                  (category) => DropdownMenuItem<String>(
                    value: category,
                    child: Text(
                      category == _allCategoriesValue
                          ? context.tr('all_categories')
                          : category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) => onCategoryFilterChanged(
              value == _allCategoriesValue ? null : value,
            ),
          ),
        ),
      ],
    );
  }
}

class _SelectFilter<T> extends StatelessWidget {
  final IconData icon;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  _SelectFilter({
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

class _OperationCard extends StatelessWidget {
  final OperationRecord record;
  final String Function(double, Currency) money;
  final VoidCallback onEdit;
  final VoidCallback? onOpenAttachment;

  _OperationCard({
    required this.record,
    required this.money,
    required this.onEdit,
    this.onOpenAttachment,
  });

  @override
  Widget build(BuildContext context) {
    final transaction = record.transaction;
    final title = transaction.note?.trim().isNotEmpty == true
        ? transaction.note!.trim()
        : record.categoryName ?? context.tr('tx_no_category');
    final date = DateFormat('dd/MM/yyyy').format(transaction.createdAt.toLocal());
    final icon = iconForCategory(record.categoryName ?? '');
    final sign = transaction.type == TxType.income ? '+' : '-';

    return GlassCard(
      key: ValueKey('operation-card-${transaction.id}'),
      margin: EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.zero,
      onTap: onOpenAttachment,
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTokens.glassFillOf(context, strong: true),
                    border: Border.all(color: AppTokens.glassBorderOf(context)),
                  ),
                  child: Icon(icon, color: AppTokens.inkOf(context), size: 22),
                ),
                SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTokens.body),
                      SizedBox(height: 2),
                      Text(
                        transaction.note?.isNotEmpty == true
                            ? '$date • ${transaction.note}'
                            : date,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTokens.caption,
                      ),
                      if (onOpenAttachment != null) ...[
                        const SizedBox(height: 6),
                        AttachmentBadge(
                          attachment: transaction.attachment!,
                          onTap: onOpenAttachment!,
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  '$sign${money(transaction.amount, transaction.currency)}',
                  textDirection: ui.TextDirection.ltr,
                  style: AppTokens.body.copyWith(fontWeight: FontWeight.w800),
                ),
                SizedBox(width: 32),
              ],
            ),
          ),
          if (onOpenAttachment != null)
            Positioned(
              top: 8,
              left: 8,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onOpenAttachment,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTokens.inkOf(context),
                      boxShadow: AppTokens.compactShadow,
                    ),
                    child: Icon(
                      Icons.visibility_outlined,
                      size: 15,
                      color: AppTokens.bgOf(context),
                    ),
                  ),
                ),
              ),
            ),
          // أيقونة قلم يمين-فوق على الكرت نفسه
          Positioned(
            top: 8,
            right: 8,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTokens.inkOf(context),
                    boxShadow: AppTokens.compactShadow,
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 15,
                    color: AppTokens.bgOf(context),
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

class _OperationsMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onRetry;

  _OperationsMessage({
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