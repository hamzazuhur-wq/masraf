/// Provider لقراءة عمليات المساحة المختارة من Supabase.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/remote/supabase_client.dart';
import '../../data/local/cache_service.dart';
import '../../data/local/sync_service.dart';
import 'workspace_providers.dart';

class OperationRecord {
  final Txn transaction;
  final String? categoryName;
  final String? categoryIcon;

  const OperationRecord({
    required this.transaction,
    this.categoryName,
    this.categoryIcon,
  });
}

final operationsProvider = FutureProvider<List<OperationRecord>>((ref) async {
  final workspaceId = ref.watch(selectedWorkspaceIdProvider);
  if (workspaceId == null) return [];

  // محاولة أونلاين أولاً، مع كاش fallback
  try {
    final rows = await supabase
        .from('transactions')
        .select('''
        id, workspace_id, category_id, type, amount, currency,
        spent_by, note, attachment, created_by, created_at, updated_at,
        categories(name, icon)
      ''')
        .eq('workspace_id', workspaceId)
        .order('created_at', ascending: false)
        .limit(100);

    // خزّن كاش (للأوفلاين)
    try {
      await LocalCache.I.write(
        LocalCache.I.txnsKey(workspaceId),
        (rows as List)
            .cast<Map<String, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
      );
    } catch (_) {}

    return (rows as List).map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      final category = row['categories'] is Map
          ? Map<String, dynamic>.from(row['categories'] as Map)
          : null;
      return OperationRecord(
        transaction: Txn.fromJson(row),
        categoryName: category?['name'] as String?,
        categoryIcon: category?['icon'] as String?,
      );
    }).toList();
  } catch (_) {
    // offline — اقرأ من الكاش
    final cached = await SyncService.cachedTxns(workspaceId);
    if (cached.isEmpty) return [];
    return cached.map((row) {
      final category = row['categories'] is Map
          ? Map<String, dynamic>.from(row['categories'] as Map)
          : null;
      return OperationRecord(
        transaction: Txn.fromJson(Map<String, dynamic>.from(row)),
        categoryName: category?['name'] as String?,
        categoryIcon: category?['icon'] as String?,
      );
    }).toList();
  }
});