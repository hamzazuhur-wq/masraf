/// Providers للإشعارات — scoped بـ workspace_id + user_id + RLS
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/remote/supabase_client.dart';
import 'auth_providers.dart';
import 'workspace_providers.dart';

/// لستة إشعارات المساحة الحالية للمستخدم الحالي (مرتّبة الأحدث أولاً، limit 100)
final notificationsProvider = FutureProvider<List<AppNotification>>((
  ref,
) async {
  final workspaceId = ref.watch(selectedWorkspaceIdProvider);
  final userId = ref.watch(currentUserIdProvider);
  if (workspaceId == null || userId == null) return [];

  final rows = await supabase
      .from('notifications')
      .select()
      .eq('workspace_id', workspaceId)
      .eq('user_id', userId)
      .order('created_at', ascending: false)
      .limit(100);

  return (rows as List)
      .map((j) => AppNotification.fromJson(Map<String, dynamic>.from(j as Map)))
      .toList();
});

/// عدد غير المقروءة
final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifs = ref.watch(notificationsProvider).valueOrNull;
  if (notifs == null) return 0;
  return notifs.where((n) => !n.isRead).length;
});

/// تعليم إشعار مقروء
Future<void> markNotificationAsRead(String notificationId) async {
  await supabase
      .from('notifications')
      .update({'is_read': true})
      .eq('id', notificationId);
}

/// تعليم الكل مقروء للمستخدم الحالي بالمساحة الحالية
Future<void> markAllNotificationsAsRead(
  String workspaceId,
  String userId,
) async {
  await supabase
      .from('notifications')
      .update({'is_read': true})
      .eq('workspace_id', workspaceId)
      .eq('user_id', userId)
      .eq('is_read', false);
}