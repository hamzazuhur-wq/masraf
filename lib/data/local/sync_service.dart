import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'cache_service.dart';
import '../remote/supabase_client.dart';

/// مزامنة بسيطة last-write-wins: سحب من Supabase → كاش، ودفع الـ queue
class SyncService {
  static Future<void> pullWorkspace(String workspaceId) async {
    try {
      final txns = await supabase
          .from('transactions')
          .select()
          .eq('workspace_id', workspaceId)
          .order('created_at', ascending: false)
          .limit(100);
      await LocalCache.I.write(
        LocalCache.I.txnsKey(workspaceId),
        (txns as List).cast<Map<String, dynamic>>(),
      );
      final cats = await supabase
          .from('categories')
          .select()
          .eq('workspace_id', workspaceId);
      await LocalCache.I.write(
        LocalCache.I.catsKey(workspaceId),
        (cats as List).cast<Map<String, dynamic>>(),
      );
    } catch (_) {
      // offline — يبقى الكاش القديم
    }
  }

  static Future<void> pushQueue() async {
    final q = await LocalCache.I.readQueue();
    if (q.isEmpty) return;
    for (final e in List<Map<String, dynamic>>.from(q)) {
      try {
        await supabase.from(e['table'] as String).insert(e['data']);
      } catch (_) {
        // يبقى في الـ queue للمحاولة القادمة
        continue;
      }
    }
    await LocalCache.I.clearQueue();
  }

  static Future<List<Map<String, dynamic>>> cachedTxns(String ws) =>
      LocalCache.I.read(LocalCache.I.txnsKey(ws));
}

final syncProvider = Provider<SyncService>((_) => SyncService());