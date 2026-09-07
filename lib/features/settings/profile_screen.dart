/// صفحة الملف الشخصي — بيانات الحساب والدور في المساحة الحالية.
library;

import 'package:flutter/material.dart';
import '../../core/l10n/app_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/spatial_backdrop.dart';
import '../../data/models/models.dart';
import '../../data/remote/supabase_client.dart';
import '../../state/providers/auth_providers.dart';
import '../../state/providers/settings_providers.dart';
import '../../state/providers/workspace_providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _saving = false;

  Future<void> _editName() async {
    final currentName = ref.read(currentUserNameProvider);
    final controller = TextEditingController(text: currentName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('edit_name')),
        content: TextField(
          controller: controller,
          autofocus: true,
          textAlign: TextAlign.right,
          decoration: InputDecoration(labelText: context.tr('field_name')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(context.tr('save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || name == currentName) return;

    setState(() => _saving = true);
    try {
      await auth.updateUser(UserAttributes(data: {'display_name': name, 'full_name': name}));
      // تأكيد التحديث محلياً — authState stream قد يتأخر
      ref.invalidate(authStateProvider);
      if (mounted) setState(() {});
      _message(context.tr('auto_049'));
    } catch (error) {
      _message(context.tr('err_update_name', {'error': error.toString()}));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('sign_out_title')),
        content: Text(context.tr('sign_out_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('sign_out')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await auth.signOut();
    if (mounted) context.go('/login');
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(currentUserEmailProvider) ?? context.tr('auto_050');
    final displayName = ref.watch(currentUserNameProvider);
    final workspace = ref.watch(selectedWorkspaceProvider).valueOrNull;
    final role = workspace == null
        ? null
        : ref.watch(currentWorkspaceRoleProvider(workspace.id)).valueOrNull;
    final initials = displayName.trim().isEmpty
        ? context.tr('avatar_fallback')
        : displayName.trim().substring(0, 1);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTokens.bgOf(context),
        body: SpatialBackdrop(
          child: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(Icons.arrow_forward_ios, size: 18),
                    ),
                    Expanded(
                      child: Text(context.tr('profile'), style: AppTokens.h1),
                    ),
                  ],
                ),
                GlassCard(
                  strong: true,
                  raised: true,
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 42,
                        backgroundColor: AppTokens.inkOf(context),
                        foregroundColor: AppTokens.bgOf(context),
                        child: Text(
                          initials,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(displayName, style: AppTokens.h1),
                      SizedBox(height: 4),
                      Text(email, style: AppTokens.caption),
                      SizedBox(height: 16),
                      SizedBox(
                        width: 150,
                        child: OutlinedButton.icon(
                          onPressed: _saving ? null : _editName,
                          icon: Icon(Icons.edit_outlined, size: 18),
                          label: Text(_saving ? '...' : context.tr('edit_name')),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('auto_051'), style: AppTokens.caption),
                      SizedBox(height: 6),
                      Text(
                        workspace?.name ?? context.tr('auto_052'),
                        style: AppTokens.body,
                      ),
                      if (role != null) ...[
                        SizedBox(height: 8),
                        Text(
                          context.tr('role_you', {'role': _roleLabel(context, role)}),
                          style: AppTokens.caption,
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 22),
                AppButton(label: context.tr('sign_out'), onPressed: _signOut),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _roleLabel(BuildContext context, WorkspaceRole role) => switch (role) {
  WorkspaceRole.owner => context.tr('role_owner'),
  WorkspaceRole.manager => context.tr('auto_031'),
  WorkspaceRole.member => context.tr('role_member'),
};