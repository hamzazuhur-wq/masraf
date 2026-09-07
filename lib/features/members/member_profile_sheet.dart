/// ورقة تفاصيل عضو — إحصائيات هذا العضو داخل المساحة الحالية فقط.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/models.dart';
import '../../state/providers/settings_providers.dart';

Future<void> showMemberProfileSheet({
  required BuildContext context,
  required WorkspaceMember member,
  required String workspaceId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    builder: (_) =>
        _MemberProfileSheet(member: member, workspaceId: workspaceId),
  );
}

class _MemberProfileSheet extends ConsumerWidget {
  final WorkspaceMember member;
  final String workspaceId;

  const _MemberProfileSheet({required this.member, required this.workspaceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(
      memberStatsProvider((workspaceId: workspaceId, userId: member.userId)),
    );
    final shortId = member.userId.length > 8
        ? member.userId.substring(0, 8)
        : member.userId;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .78,
        ),
        decoration: BoxDecoration(
          color: AppTokens.bgOf(context),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTokens.rCard),
          ),
        ),
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: context.tr('close'),
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close),
                ),
                const Spacer(),
                Text(context.tr('member_details'), style: AppTokens.h1),
              ],
            ),
            GlassCard(
              strong: true,
              raised: true,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppTokens.inkOf(context),
                    foregroundColor: AppTokens.bgOf(context),
                    child: Icon(Icons.person_outline, size: 28),
                  ),
                  SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('member_shortId', {'id': shortId}), style: AppTokens.h1),
                      Text(_roleLabel(context, member.role), style: AppTokens.caption),
                      Text(
                        context.tr('member_joined_date', {'date': _date(member.joinedAt)}),
                        style: AppTokens.caption,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 14),
            Text(context.tr('member_stats'), style: AppTokens.h1),
            SizedBox(height: 8),
            stats.when(
              loading: () => Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Text(
                context.tr('err_load_stats_detail', {'error': error.toString()}),
                style: AppTokens.caption,
              ),
              data: (value) => Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: context.tr('member_total_try'),
                          value: _money(value.totalTry),
                        ),
                      ),
                      Expanded(
                        child: _StatCard(
                          label: context.tr('member_tx_count'),
                          value: '${value.transactionCount}',
                        ),
                      ),
                    ],
                  ),
                  if (value.totalUsd > 0)
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            label: context.tr('member_total_usd'),
                            value: '\$${_money(value.totalUsd)}',
                          ),
                        ),
                        const Expanded(child: SizedBox()),
                      ],
                    ),
                  GlassCard(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr('top_expense'), style: AppTokens.caption),
                        SizedBox(height: 4),
                        Text(
                          value.topCategory == null
                              ? context.tr('home_no_tx')
                              : '${value.topCategoryIcon ?? '📦'} ${value.topCategory}',
                          style: AppTokens.body,
                        ),
                        if (value.lastCategory != null) ...[
                          SizedBox(height: 12),
                          Text(context.tr('last_tx'), style: AppTokens.caption),
                          SizedBox(height: 4),
                          Text(value.lastCategory!, style: AppTokens.body),
                        ],
                      ],
                    ),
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

class _StatCard extends StatelessWidget {
  final String label;
  final String value;

  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: EdgeInsets.all(4),
      padding: EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTokens.caption),
          SizedBox(height: 4),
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

String _roleLabel(BuildContext context, WorkspaceRole role) => switch (role) {
  WorkspaceRole.owner => context.tr('role_owner'),
  WorkspaceRole.manager => context.tr('auto_031'),
  WorkspaceRole.member => context.tr('role_member'),
};

String _money(double amount) =>
    amount.toStringAsFixed(amount == amount.roundToDouble() ? 0 : 2);

String _date(DateTime date) => '${date.day}/${date.month}/${date.year}';