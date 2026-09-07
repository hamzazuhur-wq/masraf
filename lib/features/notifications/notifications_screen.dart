/// شاشة الإشعارات — لستة إشعارات المساحة مع فلاتر وتاريخ/تصنيف وتعليم مقروء
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../../core/l10n/app_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/spatial_backdrop.dart';
import '../../data/models/models.dart';
import '../../state/providers/notification_providers.dart';
import '../../state/providers/workspace_providers.dart';

enum _NotifDateFilter { all, today, thisWeek, lastWeek, thisMonth }

const String _allNotifTypes = '__all_notif_types__';

class NotificationsScreen extends ConsumerStatefulWidget {
  NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  _NotifDateFilter _dateFilter = _NotifDateFilter.all;
  String _typeFilter = _allNotifTypes;

  String _dateLabel(_NotifDateFilter f) => switch (f) {
    _NotifDateFilter.all => context.tr('all_time'),
    _NotifDateFilter.today => context.tr('today'),
    _NotifDateFilter.thisWeek => context.tr('this_week'),
    _NotifDateFilter.lastWeek => context.tr('last_week'),
    _NotifDateFilter.thisMonth => context.tr('this_month'),
  };

  String _typeLabel(String t) => switch (t) {
    _allNotifTypes => context.tr('all_types'),
    'over_budget' => context.tr('budget_exceeded'),
    'report_weekly' => context.tr('report_weekly'),
    'report_monthly' => context.tr('report_monthly'),
    'invite' => context.tr('invite'),
    _ => t,
  };

  IconData _iconForType(String t) => switch (t) {
    'over_budget' => Icons.warning_amber_rounded,
    'report_weekly' => Icons.bar_chart_rounded,
    'report_monthly' => Icons.calendar_month_rounded,
    'invite' => Icons.mail_outline_rounded,
    _ => Icons.notifications_outlined,
  };

  List<AppNotification> _filtered(List<AppNotification> list) {
    final today = DateUtils.dateOnly(DateTime.now());
    final thisWeekStart = today.subtract(
      Duration(days: today.weekday - DateTime.monday),
    );
    final lastWeekStart = thisWeekStart.subtract(Duration(days: 7));
    final thisMonthStart = DateTime(today.year, today.month);
    return list.where((n) {
      final d = DateUtils.dateOnly(n.createdAt.toLocal());
      final matchesDate = switch (_dateFilter) {
        _NotifDateFilter.all => true,
        _NotifDateFilter.today => d == today,
        _NotifDateFilter.thisWeek =>
          !d.isBefore(thisWeekStart) &&
              d.isBefore(thisWeekStart.add(Duration(days: 7))),
        _NotifDateFilter.lastWeek =>
          !d.isBefore(lastWeekStart) && d.isBefore(thisWeekStart),
        _NotifDateFilter.thisMonth => !d.isBefore(thisMonthStart),
      };
      final matchesType =
          _typeFilter == _allNotifTypes || n.type == _typeFilter;
      return matchesDate && matchesType;
    }).toList();
  }

  Future<void> _markRead(AppNotification n) async {
    if (n.isRead) return;
    try {
      await markNotificationAsRead(n.id);
      if (mounted) ref.invalidate(notificationsProvider);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final workspace = ref.watch(selectedWorkspaceProvider).valueOrNull;
    final notifsAsync = ref.watch(notificationsProvider);

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: SpatialBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              AppTopBar(
                              title: context.tr('notifications'),
                              showBack: true,
                              onProfile: () => context.push('/profile'),
                            ),
              Expanded(
                child: notifsAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: AppTokens.inkOf(context)),
                  ),
                  error: (e, _) => _NotifMessage(
                    icon: Icons.cloud_off_outlined,
                    title: context.tr('err_load_notifications'),
                    body: '$e',
                    onRetry: () => ref.invalidate(notificationsProvider),
                  ),
                  data: (all) {
                    if (workspace == null) {
                      return _NotifMessage(
                        icon: Icons.workspaces_outlined,
                        title: context.tr('select_workspace_first'),
                        body: context.tr('select_workspace_notifications'),
                      );
                    }
                    final filtered = _filtered(all);
                    final unread = all.where((n) => !n.isRead).length;
                    return _NotificationsBody(
                      records: filtered,
                      totalCount: all.length,
                      unreadCount: unread,
                      dateFilter: _dateFilter,
                      typeFilter: _typeFilter,
                      dateLabel: _dateLabel,
                      typeLabel: _typeLabel,
                      iconForType: _iconForType,
                      onDateChanged: (v) => setState(() => _dateFilter = v),
                      onTypeChanged: (v) => setState(() => _typeFilter = v),
                      onTap: (n) async {
                        await _markRead(n);
                        if (!mounted) return;
                        // ignore: use_build_context_synchronously
                        if (n.type == 'report_weekly') {
                          // ignore: use_build_context_synchronously
                          context.push('/report/weekly');
                        } else if (n.type == 'report_monthly') {
                          // ignore: use_build_context_synchronously
                          context.push('/report/monthly');
                        }
                      },
                      onMarkAllRead: unread == 0
                          ? null
                          : () async {
                              final wsId = workspace.id;
                              final uid = all.first.userId;
                              await markAllNotificationsAsRead(wsId, uid);
                              if (mounted) {
                                ref.invalidate(notificationsProvider);
                              }
                            },
                      onRefresh: () async {
                        ref.invalidate(notificationsProvider);
                        await ref.read(notificationsProvider.future);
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

class _NotificationsBody extends StatelessWidget {
  final List<AppNotification> records;
  final int totalCount;
  final int unreadCount;
  final _NotifDateFilter dateFilter;
  final String typeFilter;
  final String Function(_NotifDateFilter) dateLabel;
  final String Function(String) typeLabel;
  final IconData Function(String) iconForType;
  final ValueChanged<_NotifDateFilter> onDateChanged;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<AppNotification> onTap;
  final VoidCallback? onMarkAllRead;
  final Future<void> Function() onRefresh;

  _NotificationsBody({
    required this.records,
    required this.totalCount,
    required this.unreadCount,
    required this.dateFilter,
    required this.typeFilter,
    required this.dateLabel,
    required this.typeLabel,
    required this.iconForType,
    required this.onDateChanged,
    required this.onTypeChanged,
    required this.onTap,
    required this.onMarkAllRead,
    required this.onRefresh,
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
              Expanded(child: Text(context.tr('all_notifications'), style: AppTokens.h1)),
              Text(context.tr('notif_count', {'count': totalCount.toString()}), style: AppTokens.caption),
              if (unreadCount > 0) ...[
                SizedBox(width: 8),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTokens.inkOf(context),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.tr('unread_detail', {'count': unreadCount.toString()}),
                    style: AppTokens.caption.copyWith(
                      color: AppTokens.bgOf(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 10),
          _NotifFilters(
            dateFilter: dateFilter,
            typeFilter: typeFilter,
            dateLabel: dateLabel,
            typeLabel: typeLabel,
            onDateChanged: onDateChanged,
            onTypeChanged: onTypeChanged,
          ),
          SizedBox(height: 8),
          if (onMarkAllRead != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onMarkAllRead,
                child: Text(context.tr('mark_all_read_btn')),
              ),
            ),
          SizedBox(height: 6),
          if (records.isEmpty)
            _NotifMessage(
              icon: Icons.notifications_off_outlined,
              title: context.tr('no_notifications_yet'),
              body: context.tr('notifications_hint'),
            )
          else
            ...records.map(
              (n) => _NotifCard(
                notification: n,
                icon: iconForType(n.type),
                onTap: () => onTap(n),
              ),
            ),
        ],
      ),
    );
  }
}

class _NotifFilters extends StatelessWidget {
  final _NotifDateFilter dateFilter;
  final String typeFilter;
  final String Function(_NotifDateFilter) dateLabel;
  final String Function(String) typeLabel;
  final ValueChanged<_NotifDateFilter> onDateChanged;
  final ValueChanged<String> onTypeChanged;

  _NotifFilters({
    required this.dateFilter,
    required this.typeFilter,
    required this.dateLabel,
    required this.typeLabel,
    required this.onDateChanged,
    required this.onTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final types = [
      _allNotifTypes,
      'over_budget',
      'report_weekly',
      'report_monthly',
      'invite',
    ];
    return Row(
      children: [
        Expanded(
          child: _NotifSelect<String>(
            icon: Icons.calendar_month_outlined,
            value: dateFilter.name,
            items: _NotifDateFilter.values
                .map(
                  (f) => DropdownMenuItem(
                    value: f.name,
                    child: Text(dateLabel(f)),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v == null) return;
              onDateChanged(
                _NotifDateFilter.values.firstWhere((e) => e.name == v),
              );
            },
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _NotifSelect<String>(
            icon: Icons.category_outlined,
            value: typeFilter,
            items: types
                .map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Text(
                      typeLabel(t),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => onTypeChanged(v ?? _allNotifTypes),
          ),
        ),
      ],
    );
  }
}

class _NotifSelect<T> extends StatelessWidget {
  final IconData icon;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  _NotifSelect({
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

class _NotifCard extends StatelessWidget {
  final AppNotification notification;
  final IconData icon;
  final VoidCallback onTap;
  _NotifCard({
    required this.notification,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('dd/MM/yyyy')
        .format(notification.createdAt.toLocal());
    final isUnread = !notification.isRead;
    return GlassCard(
      key: ValueKey('notif-card-${notification.id}'),
      margin: EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: GestureDetector(
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isUnread ? AppTokens.inkOf(context) : AppTokens.glassFillOf(context, strong: true),
                border: Border.all(color: AppTokens.glassBorderOf(context)),
              ),
              child: Icon(
                icon,
                color: isUnread ? AppTokens.bgOf(context) : AppTokens.inkOf(context),
                size: 22,
              ),
            ),
            SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: AppTokens.body.copyWith(
                            fontWeight: isUnread
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (isUnread)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppTokens.inkOf(context),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  if (notification.body != null) ...[
                    SizedBox(height: 2),
                    Text(
                      notification.body!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTokens.caption,
                    ),
                  ],
                  SizedBox(height: 2),
                  Text(
                    date,
                    style: AppTokens.caption.copyWith(color: AppTokens.inkSoftOf(context)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotifMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onRetry;
  _NotifMessage({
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
            SizedBox(height: 8),
            Text(title, style: AppTokens.h1, textAlign: TextAlign.center),
            SizedBox(height: 6),
            Text(body, style: AppTokens.body, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              SizedBox(height: 12),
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