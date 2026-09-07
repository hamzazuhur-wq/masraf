/// Provider للمساحات — المساحة الحالية + القائمة
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/models.dart';
import '../../data/remote/supabase_client.dart';
import '../../data/local/cache_service.dart';

const _kSelectedWsKey = 'baytna_selected_workspace';

/// قائمة مساحات المستخدم — مع fallback محلي عند انقطاع النت
final workspacesProvider = FutureProvider<List<Workspace>>((ref) async {
  final uid = auth.currentUser?.id;
  if (uid == null) return [];
  try {
    // استخدم RPC آمن يتجاوز RLS — يحل مشكلة جلب القوائم
    final res = await supabase.rpc('list_my_workspaces');
    final list = (res as List).map((j) => Workspace.fromJson(j)).toList();
    if (list.isNotEmpty) {
      await LocalCache.I.write(
        'workspaces_$uid',
        list.map((w) => w.toJson()).toList(),
      );
    }
    // auto-select first workspace if none selected (and persist)
    if (list.isNotEmpty) {
      final current = ref.read(selectedWorkspaceIdProvider);
      if (current == null || !list.any((w) => w.id == current)) {
        // save for next launch
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kSelectedWsKey, list.first.id);
        // schedule state update after provider completes
        Future.microtask(() {
          try {
            ref.read(selectedWorkspaceIdProvider.notifier).state = list.first.id;
          } catch (_) {}
        });
      }
    }
    return list;
  } catch (_) {
    final cached = await LocalCache.I.read('workspaces_$uid');
    if (cached.isEmpty) return [];
    return cached.map((j) => Workspace.fromJson(j)).toList();
  }
});

/// المساحة المختارة حالياً (معرف فقط) — StateProvider مع حفظ محلي
final selectedWorkspaceIdProvider = StateProvider<String?>((ref) => null);

/// حمّل القيمة المحفوظة عند بدء التطبيق — يُستدعى من main.dart
Future<void> loadSelectedWorkspace(ProviderContainer container) async {
  final prefs = await SharedPreferences.getInstance();
  final v = prefs.getString(_kSelectedWsKey);
  if (v != null && v.isNotEmpty) {
    container.read(selectedWorkspaceIdProvider.notifier).state = v;
  }
}

/// احفظ عند كل تغيير — يُستدعى من main.dart عبر listen
Future<void> persistSelectedWorkspace(String? id) async {
  final prefs = await SharedPreferences.getInstance();
  if (id == null) {
    await prefs.remove(_kSelectedWsKey);
  } else {
    await prefs.setString(_kSelectedWsKey, id);
  }
}

/// المساحة المختارة ككائن
final selectedWorkspaceProvider = FutureProvider<Workspace?>((ref) async {
  final id = ref.watch(selectedWorkspaceIdProvider);
  if (id == null) return null;
  final res = await supabase
      .from('workspaces')
      .select()
      .eq('id', id)
      .maybeSingle();
  return res == null ? null : Workspace.fromJson(res);
});