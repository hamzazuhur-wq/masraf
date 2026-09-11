/// الرئيسية — ملخص مالي للمساحة المختارة.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../core/motion/motion_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/spatial_backdrop.dart';
import '../../data/models/models.dart';
import '../transactions/add_tx_sheet.dart';
import '../transactions/attachment_viewer.dart';
import '../../state/providers/auth_providers.dart';
import '../../state/providers/home_providers.dart';
import '../../state/providers/notification_providers.dart';
import '../../state/providers/operations_providers.dart';
import '../../state/providers/pending_quick_add_provider.dart';
import '../../state/providers/transaction_providers.dart';
import '../../state/providers/workspace_providers.dart';
import '../../features/share/share_handler.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // تخطي plugin في الاختبارات (بدون استيراد flutter_test)
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (bindingName.contains('Test')) return;
    Future.microtask(() {
      try {
        initShareListener(ref);
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    disposeShareListener();
    super.dispose();
  }

  String _money(double value, String currency) {
    final formatted = NumberFormat('#,##0', 'tr_TR').format(value);
    return currency == 'USD' ? '\$$formatted' : '₺$formatted';
  }

  Future<void> _openAdd(
    BuildContext context,
    WidgetRef ref,
    Workspace workspace, {
    String? sharePath,
  }) async {
    try {
      final categories = await ref.read(
        workspaceCategoriesProvider(workspace.id).future,
      );
      if (!context.mounted) return;

      final options = categories
          .map(
            (category) => AddTransactionCategory(
              id: category.id,
              label: category.name,
              type: category.type,
              icon: iconForCategory(category.name),
            ),
          )
          .toList();

      final result = await showModalBottomSheet<AddTransactionDraft>(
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
          initialAttachmentPath: sharePath,
          initialCategory: sharePath != null ? context.tr('cat_invoices') : null,
          onSubmit: (draft) async {
            await insertTransaction(
              workspaceId: workspace.id,
              categoryId: draft.categoryId!,
              type: draft.type,
              amount: draft.amount,
              currency: draft.currency,
              note: draft.note,
              attachmentFilePath: draft.attachmentPath,
            );
          },
        ),
      );
      if (result != null) {
        ref.invalidate(homeSummaryProvider);
        ref.invalidate(operationsProvider);
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('err_load_cats_detail', {'error': error.toString()}))));
    }
  }

  Future<void> _openEditHome(BuildContext context, HomeTransaction tx) async {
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
      if (!context.mounted) return;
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
          initialType: tx.isIncome ? TxType.income : TxType.expense,
          initialCategory: tx.categoryName,
          editingId: tx.id,
          editingAmount: tx.amount,
          editingCurrency: tx.currency == 'USD' ? Currency.usd : Currency.tryCode,
          editingNote: tx.note,
          editingCategoryId: tx.categoryId,
          initialAttachmentPath: tx.attachment,
          onSubmit: (draft) async {
            await updateTransaction(
              id: tx.id,
              workspaceId: workspace.id,
              categoryId: draft.categoryId!,
              type: draft.type,
              amount: draft.amount,
              currency: draft.currency,
              note: draft.note,
              attachmentFilePath: draft.attachmentPath,
              existingAttachmentUrl: tx.attachment,
            );
          },
          onDelete: () async {
            await deleteTransaction(id: tx.id, workspaceId: workspace.id);
          },
        ),
      );
      ref.invalidate(homeSummaryProvider);
      ref.invalidate(operationsProvider);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('err_open_edit_detail', {'error': e.toString()}))),
      );
    }
  }

  bool _openingSharedTransaction = false;
  bool _openingQuickAdd = false;

  Future<void> _openPendingQuickAdd(
    BuildContext context,
    WidgetRef ref,
    Workspace? workspace,
  ) async {
    if (workspace == null || _openingQuickAdd) return;
    _openingQuickAdd = true;
    ref.read(pendingQuickAddProvider.notifier).state = false;
    try {
      await _openAdd(context, ref, workspace);
      if (mounted) ref.invalidate(homeSummaryProvider);
    } finally {
      _openingQuickAdd = false;
    }
  }

  Future<void> _openPendingShareWhenReady(
    BuildContext context,
    WidgetRef ref,
    Workspace? workspace,
    PendingShare? pendingShare,
  ) async {
    if (workspace == null || pendingShare == null || _openingSharedTransaction) {
      return;
    }
    _openingSharedTransaction = true;
    // امسح الحالة قبل الفتح حتى لا تتكرر عند إعادة البناء.
    ref.read(pendingShareProvider.notifier).state = null;
    try {
      await _openAdd(context, ref, workspace, sharePath: pendingShare.path);
      if (mounted) ref.invalidate(homeSummaryProvider);
    } finally {
      _openingSharedTransaction = false;
    }
  }

  Widget _staggerEntry(Widget child, int index) {
    return child
        .animate(delay: Duration(milliseconds: index * 80))
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.05, end: 0, duration: 300.ms, curve: Curves.easeOutCubic)
        .scale(begin: Offset(0.97, 0.97), duration: 300.ms, curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final workspace = ref.watch(selectedWorkspaceProvider).valueOrNull;
    final pendingShare = ref.watch(pendingShareProvider);
    final pendingQuickAdd = ref.watch(pendingQuickAddProvider);
    final summary = ref.watch(homeSummaryProvider);
    final email = ref.watch(currentUserEmailProvider);
    // Quick Add: إذا وصل الرابط قبل بناء HomeScreen، نفّذه بعد جاهزية الصفحة.
    if (pendingQuickAdd && workspace != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openPendingQuickAdd(context, ref, workspace);
        }
      });
    }

    // إذا وصلت مشاركة من برا → افتح شاشة الإضافة تلقائياً
    ref.listen<PendingShare?>(pendingShareProvider, (prev, next) {
      if (next == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openPendingShareWhenReady(this.context, ref, workspace, next);
        }
      });
    });

    // لأن Workspace قد يصبح جاهزاً بعد وصول المشاركة، نعيد المحاولة عند كل rebuild.
    if (pendingShare != null && workspace != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openPendingShareWhenReady(this.context, ref, workspace, pendingShare);
        }
      });
    }

    // Phase 3 — Quick Add Widget tap → افتح شاشة الإضافة مباشرة
    ref.listen<bool>(pendingQuickAddProvider, (prev, next) async {
      if (!next || workspace == null) return;
      await _openPendingQuickAdd(context, ref, workspace);
    });

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: SpatialBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              AppTopBar(
                title: workspace?.name ?? context.tr('nav_home'),
                onBell: () => context.push('/notifications'),
                unreadCount: ref.watch(unreadNotificationsCountProvider),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: AppTokens.inkOf(context),
                      child: IconButton(
                        tooltip: context.tr('profile'),
                        padding: EdgeInsets.zero,
                        onPressed: () => context.push('/profile'),
                        icon: Text(
                          (email?.isNotEmpty ?? false)
                              ? email![0].toUpperCase()
                              : context.tr('avatar_fallback'),
                          style: TextStyle(color: AppTokens.bgOf(context)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: summary.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: AppTokens.inkOf(context)),
                  ),
                  error: (error, _) => _MessageCard(
                    title: context.tr('err_load_data'),
                    body: '$error',
                    onRetry: () => ref.invalidate(homeSummaryProvider),
                  ),
                  data: (data) {
                    if (workspace == null) {
                      return _MessageCard(
                        title: context.tr('welcome'),
                        body:
                            context.tr('no_workspace_hint'),
                        actionLabel: context.tr('go_workspaces'),
                        onAction: () => context.go('/workspaces'),
                      );
                    }
                    return RefreshIndicator(
                      color: AppTokens.inkOf(context),
                      onRefresh: () async {
                        ref.invalidate(homeSummaryProvider);
                        await ref.read(homeSummaryProvider.future);
                      },
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                                                  _staggerEntry(
                                                    GlassCard(
                                                      strong: true,
                                                      raised: true,
                                                      margin: EdgeInsets.zero,
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Text(
                                                            context.tr('home_balance_current'),
                                                            style: AppTokens.caption,
                                                          ),
                                                          SizedBox(height: 6),
                                                          Text(
                                                            _money(data.balanceTry, 'TRY'),
                                                            style: AppTokens.display,
                                                          ),
                                                          SizedBox(height: 4),
                                                          Text(
                                                            context.tr('home_balance_desc'),
                                                            style: AppTokens.caption,
                                                          ),
                                                          if (data.balanceUsd != 0) ...[
                                                            SizedBox(height: 8),
                                                            Text(
                                                              _money(data.balanceUsd, 'USD'),
                                                              style: AppTokens.h1,
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                    ),
                                                    0,
                                                  ),
                                                  _staggerEntry(SizedBox(height: 4), 1),
                                                  _staggerEntry(
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: _MetricCard(
                                                            label: context.tr('home_expenses'),
                                                            value: _money(data.expenseTry, 'TRY'),
                                                            icon: Icons.arrow_upward_rounded,
                                                          ),
                                                        ),
                                                        Expanded(
                                                          child: _MetricCard(
                                                            label: context.tr('home_incomes'),
                                                            value: _money(data.incomeTry, 'TRY'),
                                                            icon: Icons.arrow_downward_rounded,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    2,
                                                  ),
                                                  _staggerEntry(SizedBox(height: 12), 3),
                                                  _staggerEntry(
                                                                                                      _PressableAddCard(
                                                                                                        onTap: () => _openAdd(context, ref, workspace),
                                                                                                        label: context.tr('add_tx'),
                                                                                                      ),
                                                                                                      4,
                                                                                                    ),
                                                  _staggerEntry(SizedBox(height: 16), 5),
                                                  _staggerEntry(Text(context.tr('home_recent'), style: AppTokens.h1), 6),
                                                  _staggerEntry(SizedBox(height: 4), 7),
                                                  if (data.recent.isEmpty)
                                                    _staggerEntry(
                                                      GlassCard(
                                                        margin: EdgeInsets.zero,
                                                        child: Text(
                                                          context.tr('home_empty'),
                                                          style: AppTokens.body,
                                                        ),
                                                      ),
                                                      8,
                                                    )
                                                  else
                                                    ...data.recent.asMap().entries.map(
                                                      (entry) => _staggerEntry(
                                                        _TransactionCard(
                                                          transaction: entry.value,
                                                          money: _money,
                                                          onEdit: () => _openEditHome(context, entry.value),
                                                          onAttachment: entry.value.attachment?.trim().isNotEmpty == true
                                                              ? () => showAttachmentViewer(context, entry.value.attachment!)
                                                              : null,
                                                        ),
                                                        entry.key + 8,
                                                      ),
                                                    ),
                                                ],
                      ),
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

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: EdgeInsets.all(4),
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTokens.inkSoftOf(context), size: 18),
          SizedBox(height: 8),
          Text(label, style: AppTokens.caption),
          SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(value, style: AppTokens.h1),
          ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final HomeTransaction transaction;
  final String Function(double, String) money;
  final VoidCallback onEdit;
  final VoidCallback? onAttachment;

  const _TransactionCard({
    required this.transaction,
    required this.money,
    required this.onEdit,
    this.onAttachment,
  });

  @override
  Widget build(BuildContext context) {
    final title = transaction.note?.trim().isNotEmpty == true
        ? transaction.note!.trim()
        : transaction.categoryName ?? context.tr('tx_no_category');
    final date = DateFormat('dd/MM').format(transaction.createdAt.toLocal());
    return GlassCard(
      margin: EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Text(
                  transaction.categoryIcon ?? '•',
                  style: TextStyle(fontSize: 22),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTokens.body),
                      Text(date, style: AppTokens.caption),
                    ],
                  ),
                ),
                Text(
                  '${transaction.isIncome ? '+' : '-'}${money(transaction.amount, transaction.currency)}',
                  style: AppTokens.body.copyWith(fontWeight: FontWeight.w800),
                ),
                SizedBox(width: 32),
              ],
            ),
          ),
          if (onAttachment != null)
            Positioned(
              top: 8,
              left: 8,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onAttachment,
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
                      size: 16,
                      color: AppTokens.bgOf(context),
                    ),
                  ),
                ),
              ),
            ),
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

class _MessageCard extends StatelessWidget {
  final String title;
  final String body;
  final VoidCallback? onRetry;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _MessageCard({required this.title, required this.body, this.onRetry, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassCard(
        margin: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
            if (onAction != null && actionLabel != null) ...[
              SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTokens.inkOf(context),
                    foregroundColor: AppTokens.bgOf(context),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// كارد "إضافة عملية" — الزر الرئيسي للإضافة.
/// ارتفاع 150dp، scale 0.97 عند الضغط، ripple ناعم.
class _PressableAddCard extends StatefulWidget {
  final VoidCallback onTap;
  final String label;

  const _PressableAddCard({
      required this.onTap,
      required this.label,
    });

  @override
  State<_PressableAddCard> createState() => _PressableAddCardState();
}

class _PressableAddCardState extends State<_PressableAddCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? MotionTheme.pressScaleDown : MotionTheme.pressScaleUp,
      duration: MotionTheme.quickInteractionDuration,
      curve: Curves.easeOutCubic,
      child: GlassCard(
        margin: EdgeInsets.zero,
        strong: true,
        raised: true,
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: widget.onTap,
          onHighlightChanged: (v) => setState(() => _pressed = v),
          child: SizedBox(
            height: 150,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_circle_outline_rounded,
                    size: 32,
                    color: AppTokens.inkOf(context),
                  ),
                  SizedBox(width: 12),
                  Text(
                    widget.label,
                    style: AppTokens.h1,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}