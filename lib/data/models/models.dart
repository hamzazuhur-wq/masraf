/// نماذج البيانات — تطابق أسماء أعمدة schema.sql
library;

import 'package:flutter/foundation.dart';

enum WorkspaceRole { owner, manager, member }

enum TxType { expense, income }

enum Currency { tryCode, usd }

class Workspace extends ChangeNotifier {
  final String id;
  final String name;
  final String icon;
  final String ownerId;
  final String inviteCode;
  final double exchangeRate;
  final DateTime createdAt;

  Workspace({
    required this.id,
    required this.name,
    this.icon = '🏠',
    required this.ownerId,
    required this.inviteCode,
    this.exchangeRate = 40,
    required this.createdAt,
  });

  factory Workspace.fromJson(Map<String, dynamic> j) => Workspace(
    id: j['id'],
    name: j['name'],
    icon: j['icon'] ?? '🏠',
    ownerId: j['owner_id'],
    inviteCode: j['invite_code'],
    exchangeRate: (j['exchange_rate'] ?? 40).toDouble(),
    createdAt: DateTime.parse(j['created_at']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'owner_id': ownerId,
    'invite_code': inviteCode,
    'exchange_rate': exchangeRate,
    'created_at': createdAt.toIso8601String(),
  };
}

class WorkspaceMember extends ChangeNotifier {
  final String workspaceId;
  final String userId;
  final WorkspaceRole role;
  final DateTime joinedAt;
  final String? displayName;
  final String? email;

  WorkspaceMember({
    required this.workspaceId,
    required this.userId,
    this.role = WorkspaceRole.member,
    required this.joinedAt,
    this.displayName,
    this.email,
  });

  factory WorkspaceMember.fromJson(Map<String, dynamic> j) => WorkspaceMember(
    workspaceId: j['workspace_id'],
    userId: j['user_id'],
    role: WorkspaceRole.values.firstWhere(
      (r) => r.name == (j['role'] ?? j['member_role'] ?? 'member'),
      orElse: () => WorkspaceRole.member,
    ),
    joinedAt: DateTime.parse(j['joined_at']),
    displayName: j['display_name'] as String?,
    email: j['email'] as String?,
  );
}

class Category extends ChangeNotifier {
  final String id;
  final String workspaceId;
  final String name;
  final String icon;
  final TxType type;
  final String? parentId;
  final double budget;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  Category({
    required this.id,
    required this.workspaceId,
    required this.name,
    this.icon = '📦',
    required this.type,
    this.parentId,
    this.budget = 0,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Category.fromJson(Map<String, dynamic> j) => Category(
    id: j['id'],
    workspaceId: j['workspace_id'],
    name: j['name'],
    icon: j['icon'] ?? '📦',
    type: TxType.values.firstWhere(
      (t) => t.name == (j['type'] ?? 'expense'),
      orElse: () => TxType.expense,
    ),
    parentId: j['parent_id'],
    budget: (j['budget'] ?? 0).toDouble(),
    createdBy: j['created_by'],
    createdAt: DateTime.parse(j['created_at']),
    updatedAt: DateTime.parse(j['updated_at']),
  );
}

class Txn extends ChangeNotifier {
  final String id;
  final String workspaceId;
  final String? categoryId;
  final TxType type;
  final double amount;
  final Currency currency;
  final String spentBy;
  final String? note;
  final String? attachment;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  Txn({
    required this.id,
    required this.workspaceId,
    this.categoryId,
    required this.type,
    required this.amount,
    this.currency = Currency.tryCode,
    required this.spentBy,
    this.note,
    this.attachment,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
    id: j['id'],
    workspaceId: j['workspace_id'],
    categoryId: j['category_id'],
    type: TxType.values.firstWhere(
      (t) => t.name == (j['type'] ?? 'expense'),
      orElse: () => TxType.expense,
    ),
    amount: (j['amount'] ?? 0).toDouble(),
    currency: (j['currency'] == 'USD' ? Currency.usd : Currency.tryCode),
    spentBy: j['spent_by'],
    note: j['note'],
    attachment: j['attachment'],
    createdBy: j['created_by'],
    createdAt: DateTime.parse(j['created_at']),
    updatedAt: DateTime.parse(j['updated_at']),
  );
}

class AppNotification extends ChangeNotifier {
  final String id;
  final String workspaceId;
  final String userId;
  final String type;
  final String title;
  final String? body;
  final bool isRead;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.workspaceId,
    required this.userId,
    required this.type,
    required this.title,
    this.body,
    this.isRead = false,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id'],
    workspaceId: j['workspace_id'],
    userId: j['user_id'],
    type: j['type'],
    title: j['title'],
    body: j['body'],
    isRead: j['is_read'] ?? false,
    createdAt: DateTime.parse(j['created_at']),
  );
}