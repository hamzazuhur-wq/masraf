/// بيانات وإجراءات إعدادات المساحة — كل الاستعلامات مربوطة بـ workspace_id.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_l10n.dart';

import '../../data/models/models.dart';
import '../../data/remote/supabase_client.dart';
import 'auth_providers.dart';

final workspaceSettingsCategoriesProvider =
    FutureProvider.family<List<Category>, String>((ref, workspaceId) async {
      final rows = await supabase
          .from('categories')
          .select()
          .eq('workspace_id', workspaceId)
          .order('type')
          .order('created_at');
      return (rows as List)
          .map(
            (row) => Category.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .toList();
    });

final workspaceMembersProvider =
    FutureProvider.family<List<WorkspaceMember>, String>((
      ref,
      workspaceId,
    ) async {
      final rows = await supabase.rpc(
        'list_workspace_members',
        params: {'p_workspace_id': workspaceId},
      );
      return (rows as List)
          .map(
            (row) =>
                WorkspaceMember.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .toList();
    });

final currentWorkspaceRoleProvider =
    FutureProvider.family<WorkspaceRole?, String>((ref, workspaceId) async {
      final uid = ref.watch(currentUserIdProvider);
      if (uid == null) return null;
      final row = await supabase
          .from('workspace_members')
          .select('role')
          .eq('workspace_id', workspaceId)
          .eq('user_id', uid)
          .maybeSingle();
      if (row == null) return null;
      return WorkspaceRole.values.firstWhere(
        (role) => role.name == row['role'],
        orElse: () => WorkspaceRole.member,
      );
    });

class MemberStats {
  final double totalTry;
  final double totalUsd;
  final int transactionCount;
  final String? topCategory;
  final String? topCategoryIcon;
  final String? lastCategory;
  final DateTime? lastTransactionAt;

  const MemberStats({
    required this.totalTry,
    required this.totalUsd,
    required this.transactionCount,
    this.topCategory,
    this.topCategoryIcon,
    this.lastCategory,
    this.lastTransactionAt,
  });
}

final memberStatsProvider =
    FutureProvider.family<MemberStats, ({String workspaceId, String userId})>((
      ref,
      key,
    ) async {
      final rows = await supabase
          .from('transactions')
          .select('amount, currency, type, created_at, categories(name, icon)')
          .eq('workspace_id', key.workspaceId)
          .eq('spent_by', key.userId)
          .eq('type', 'expense')
          .order('created_at', ascending: false);

      var totalTry = 0.0;
      var totalUsd = 0.0;
      final byCategory = <String, double>{};
      final categoryIcons = <String, String?>{};
      String? topIcon;
      String? lastCategory;
      DateTime? lastAt;

      for (final raw in rows as List) {
        final row = Map<String, dynamic>.from(raw as Map);
        final amount = (row['amount'] ?? 0).toDouble();
        if (row['currency'] == 'USD') {
          totalUsd += amount;
        } else {
          totalTry += amount;
        }
        final category = row['categories'];
        final categoryMap = category is Map
            ? Map<String, dynamic>.from(category)
            : <String, dynamic>{};
        final name = categoryMap['name'] as String? ?? trFor('ar','uncategorized');
        byCategory[name] = (byCategory[name] ?? 0) + amount;
        categoryIcons[name] = categoryMap['icon'] as String?;
        if (lastCategory == null) {
          lastCategory = name;
          lastAt = DateTime.tryParse(row['created_at'] as String? ?? '');
        }
      }

      String? topCategory;
      if (byCategory.isNotEmpty) {
        topCategory = byCategory.entries
            .reduce((a, b) => a.value >= b.value ? a : b)
            .key;
        topIcon = categoryIcons[topCategory];
      }

      return MemberStats(
        totalTry: totalTry,
        totalUsd: totalUsd,
        transactionCount: (rows as List).length,
        topCategory: topCategory,
        topCategoryIcon: topIcon,
        lastCategory: lastCategory,
        lastTransactionAt: lastAt,
      );
    });

Future<void> updateWorkspaceExchangeRate({
  required String workspaceId,
  required double exchangeRate,
}) async {
  await supabase
      .from('workspaces')
      .update({'exchange_rate': exchangeRate})
      .eq('id', workspaceId);
}

/// تصفير جميع بيانات المساحة (المعاملات والتصنيفات) مع الحفاظ على المساحة والأعضاء.
Future<void> resetWorkspaceData(String workspaceId) async {
  // 1. حذف جميع المعاملات
  await supabase.from('transactions').delete().eq('workspace_id', workspaceId);
  // 2. حذف جميع التصنيفات
  await supabase.from('categories').delete().eq('workspace_id', workspaceId);
}

Future<void> deleteWorkspace(String workspaceId) async {
  await supabase.from('workspaces').delete().eq('id', workspaceId);
}

Future<void> insertWorkspaceCategory({
  required String workspaceId,
  required String name,
  required String icon,
  required TxType type,
  required double budget,
  String? parentId,
}) async {
  final uid = auth.currentUser?.id;
  if (uid == null) throw StateError(trFor('ar','auto_125'));
  await supabase.from('categories').insert({
    'workspace_id': workspaceId,
    'name': name,
    'icon': icon,
    'type': type == TxType.income ? 'income' : 'expense',
    'budget': budget,
    'parent_id': parentId,
    'created_by': uid,
  });
}

Future<void> updateWorkspaceCategory({
  required String categoryId,
  required String name,
  required String icon,
  required TxType type,
  required double budget,
  String? parentId,
}) async {
  await supabase
      .from('categories')
      .update({
        'name': name,
        'icon': icon,
        'type': type == TxType.income ? 'income' : 'expense',
        'budget': budget,
        'parent_id': parentId,
      })
      .eq('id', categoryId);
}

Future<void> deleteWorkspaceCategory(String categoryId) async {
  await supabase.from('categories').delete().eq('id', categoryId);
}

Future<void> updateWorkspaceMemberRole({
  required String workspaceId,
  required String userId,
  required WorkspaceRole role,
}) async {
  await supabase
      .from('workspace_members')
      .update({'role': role.name})
      .eq('workspace_id', workspaceId)
      .eq('user_id', userId);
}

Future<void> removeWorkspaceMember({
  required String workspaceId,
  required String userId,
}) async {
  await supabase
      .from('workspace_members')
      .delete()
      .eq('workspace_id', workspaceId)
      .eq('user_id', userId);
}