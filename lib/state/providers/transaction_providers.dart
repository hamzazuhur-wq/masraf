/// بيانات التصنيفات وحفظ العمليات في Supabase.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/l10n/app_l10n.dart';

import '../../data/remote/supabase_client.dart';
import '../../data/local/cache_service.dart';

import 'dart:io';

/// رفع الإيصال إلى Storage وإرجاع الـ URL العام (أو null لو فشل)
Future<String?> uploadReceipt({
  required String workspaceId,
  required String filePath,
}) async {
  try {
    final file = File(filePath);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    final name = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : 'receipt';
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : 'jpg';
    final objectPath =
        '$workspaceId/${DateTime.now().millisecondsSinceEpoch}_$name';
    final contentType = switch (ext) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      'xls' => 'application/vnd.ms-excel',
      'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'doc' => 'application/msword',
      'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'csv' => 'text/csv',
      'txt' => 'text/plain',
      _ => 'application/octet-stream',
    };
    await supabase.storage
        .from('receipts')
        .uploadBinary(
          objectPath,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    final url = supabase.storage.from('receipts').getPublicUrl(objectPath);
    return url;
  } catch (_) {
    return null;
  }
}

final workspaceCategoriesProvider =
    FutureProvider.family<List<Category>, String>((ref, workspaceId) async {
      final rows = await supabase
          .from('categories')
          .select()
          .eq('workspace_id', workspaceId)
          .order('created_at');

      return (rows as List)
          .map(
            (row) => Category.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .where((category) => category.parentId == null)
          .toList();
    });

Future<Map<String, dynamic>> insertTransaction({
  required String workspaceId,
  required String categoryId,
  required TxType type,
  required double amount,
  required Currency currency,
  String? note,
  String? attachmentUrl,
  String? attachmentFilePath,
}) async {
  final userId = auth.currentUser?.id;
  if (userId == null) {
    throw StateError(trFor('ar','auto_126'));
  }

  String? finalAttachment = attachmentUrl;
  if (finalAttachment == null && attachmentFilePath != null) {
    finalAttachment = await uploadReceipt(
      workspaceId: workspaceId,
      filePath: attachmentFilePath,
    );
    if (finalAttachment == null) {
      throw StateError(trFor('ar','auto_127'));
    }
  }

  final payload = {
    'workspace_id': workspaceId,
    'category_id': categoryId,
    'type': type == TxType.income ? 'income' : 'expense',
    'amount': amount,
    'currency': currency == Currency.usd ? 'USD' : 'TRY',
    'spent_by': userId,
    'note': note,
    'attachment': finalAttachment,
    'created_by': userId,
  };

  try {
    final row = await supabase
        .from('transactions')
        .insert(payload)
        .select(
          'id, workspace_id, category_id, type, amount, currency, '
          'spent_by, note, attachment, created_by, created_at, updated_at',
        )
        .single();
    return Map<String, dynamic>.from(row);
  } catch (_) {
    // offline — احفظ في الـ queue + كاش للقراءة الفورية
    final optimistic = {
      ...payload,
      'id': 'local_${DateTime.now().millisecondsSinceEpoch}',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
    try {
      await LocalCache.I.pushQueue({'table': 'transactions', 'data': payload});
      final cached = await LocalCache.I.read(LocalCache.I.txnsKey(workspaceId));
      cached.insert(0, optimistic);
      await LocalCache.I.write(LocalCache.I.txnsKey(workspaceId), cached);
    } catch (_) {}
    return optimistic;
  }
}

Future<Map<String, dynamic>> updateTransaction({
  required String id,
  required String workspaceId,
  required String categoryId,
  required TxType type,
  required double amount,
  required Currency currency,
  String? note,
  String? attachmentFilePath,
  String? existingAttachmentUrl,
}) async {
  final userId = auth.currentUser?.id;
  if (userId == null) throw StateError(trFor('ar','auto_128'));
  String? finalAttachment = existingAttachmentUrl;
  if (attachmentFilePath != null) {
    // لو نفس الملف القديم (URL) ما نرفع مرة ثانية
    if (attachmentFilePath == existingAttachmentUrl) {
      finalAttachment = existingAttachmentUrl;
    } else {
      finalAttachment = await uploadReceipt(
        workspaceId: workspaceId,
        filePath: attachmentFilePath,
      );
      if (finalAttachment == null) {
        throw StateError(trFor('ar','auto_129'));
      }
    }
  }
  final payload = {
    'category_id': categoryId,
    'type': type == TxType.income ? 'income' : 'expense',
    'amount': amount,
    'currency': currency == Currency.usd ? 'USD' : 'TRY',
    'note': note,
    'attachment': finalAttachment,
  };
  try {
    final row = await supabase
        .from('transactions')
        .update(payload)
        .eq('id', id)
        .eq('workspace_id', workspaceId)
        .select(
          'id, workspace_id, category_id, type, amount, currency, '
          'spent_by, note, attachment, created_by, created_at, updated_at',
        )
        .single();
    return Map<String, dynamic>.from(row);
  } catch (e) {
    throw StateError(trFor('ar','err_update_tx_detail', {'error': e.toString()}));
  }
}

Future<void> deleteTransaction({
  required String id,
  required String workspaceId,
}) async {
  try {
    await supabase
        .from('transactions')
        .delete()
        .eq('id', id)
        .eq('workspace_id', workspaceId);
  } catch (e) {
    throw StateError(trFor('ar','err_delete_tx_detail', {'error': e.toString()}));
  }
}