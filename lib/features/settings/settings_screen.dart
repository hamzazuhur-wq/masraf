/// إعدادات بيتنا — المساحة، الأعضاء، والتصنيفات.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/spatial_backdrop.dart';
import '../../data/models/models.dart';
import '../../data/remote/supabase_client.dart';
import '../../features/members/member_profile_sheet.dart';
import '../../features/settings/profile_screen.dart';
import '../../features/workspaces/workspaces_screen.dart';
import '../../state/providers/operations_providers.dart';
import '../../state/providers/settings_providers.dart';
import '../../state/providers/theme_providers.dart';
import '../../state/providers/workspace_providers.dart';

enum _SettingsPage { home, workspace, categories }

class SettingsScreen extends ConsumerStatefulWidget {
  SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  _SettingsPage _page = _SettingsPage.home;

  void _go(_SettingsPage page) => setState(() => _page = page);

  Future<void> _showAppearance() async {
    final mode = await showDialog<ThemeMode>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.tr('appearance_title')),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ThemeMode.light),
            child: Text(context.tr('appearance_light')),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ThemeMode.dark),
            child: Text(context.tr('appearance_dark')),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ThemeMode.system),
            child: Text(context.tr('appearance_system')),
          ),
        ],
      ),
    );
    if (mode != null) {
      await ref.read(themeModeProvider.notifier).setThemeMode(mode);
    }
  }

  Future<void> _showLanguage() async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.tr('language_title')),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'ar'),
            child: Text(context.tr('lang_ar')),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'en'),
            child: Text(context.tr('lang_en')),
          ),
        ],
      ),
    );
    if (code != null) await ref.read(localeProvider.notifier).setLocale(code);
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: context.tr('about_title'),
      applicationVersion: '1.0.0',
      applicationLegalese: context.tr('about_legal'),
      children: [SizedBox(height: 12), Text(context.tr('about_body'))],
    );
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

  @override
  Widget build(BuildContext context) {
    final workspace = ref.watch(selectedWorkspaceProvider);
    return Scaffold(
      backgroundColor: AppTokens.bgOf(context),
      body: SpatialBackdrop(
        child: SafeArea(
          child: workspace.when(
            loading: () => Center(child: CircularProgressIndicator()),
            error: (error, _) => _ErrorState(error: error),
            data: (value) {
              if (value == null) return _NoWorkspaceState();
              return switch (_page) {
                _SettingsPage.home => _SettingsHome(
                                  workspace: value,
                                  onWorkspace: () => _go(_SettingsPage.workspace),
                                  onCategories: () => _go(_SettingsPage.categories),
                                  onProfile: () => Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => ProfileScreen()),
                                  ),
                                  onAppearance: _showAppearance,
                                  onLanguage: _showLanguage,
                                  onAbout: _showAbout,
                                  onSignOut: _signOut,
                                  onSwitchWorkspace: () => Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => WorkspacesScreen()),
                                  ),
                                ),
                _SettingsPage.workspace => _WorkspaceSettings(
                  workspace: value,
                  onBack: () => _go(_SettingsPage.home),
                ),
                _SettingsPage.categories => _CategoriesSettings(
                  workspace: value,
                  onBack: () => _go(_SettingsPage.home),
                ),
              };
            },
          ),
        ),
      ),
    );
  }
}

class _SettingsHome extends StatelessWidget {
  final Workspace workspace;
  final VoidCallback onWorkspace;
  final VoidCallback onCategories;
  final VoidCallback onProfile;
  final VoidCallback onAppearance;
  final VoidCallback onLanguage;
  final VoidCallback onAbout;
  final VoidCallback onSignOut;
  final VoidCallback onSwitchWorkspace;

  _SettingsHome({
    required this.workspace,
    required this.onWorkspace,
    required this.onCategories,
    required this.onProfile,
    required this.onAppearance,
    required this.onLanguage,
    required this.onAbout,
    required this.onSignOut,
    required this.onSwitchWorkspace,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _staggerEntry(Text(context.tr('settings'), style: AppTokens.h1), 0),
                _staggerEntry(SizedBox(height: 8), 1),
                _staggerEntry(
                  Text(
                    context.tr('settings_subtitle', {'name': workspace.name}),
                    style: AppTokens.caption,
                  ),
                  2,
                ),
                _staggerEntry(SizedBox(height: 20), 3),
                _staggerEntry(
                  _SettingsTile(
                    key: ValueKey('settings-profile-tile'),
                    icon: Icons.person_outline,
                    title: context.tr('profile'),
                    subtitle: context.tr('profile_sub'),
                    onTap: onProfile,
                  ),
                  4,
                ),
                _staggerEntry(
                  _SettingsTile(
                    key: ValueKey('settings-workspace-tile'),
                    icon: Icons.groups_outlined,
                    title: context.tr('workspace_members'),
                    subtitle: context.tr('workspace_members_sub'),
                    onTap: onWorkspace,
                  ),
                  5,
                ),
                _staggerEntry(
                  _SettingsTile(
                    key: ValueKey('settings-categories-tile'),
                    icon: Icons.category_outlined,
                    title: context.tr('categories'),
                    subtitle: context.tr('categories_sub'),
                    onTap: onCategories,
                  ),
                  6,
                ),
        _staggerEntry(
                  _SettingsTile(
                    icon: Icons.swap_horiz_outlined,
                    title: context.tr('switch_workspace'),
                    subtitle: workspace.name,
                    onTap: onSwitchWorkspace,
                  ),
                  7,
                ),
                _staggerEntry(
                  _SettingsTile(
                    icon: Icons.contrast_outlined,
                    title: context.tr('appearance'),
                    subtitle: context.tr('appearance_sub'),
                    onTap: onAppearance,
                  ),
                  8,
                ),
                _staggerEntry(
                  _SettingsTile(
                    icon: Icons.language_outlined,
                    title: context.tr('language'),
                    subtitle: context.tr('language_sub'),
                    onTap: onLanguage,
                  ),
                  9,
                ),
                _staggerEntry(
                  _SettingsTile(
                    icon: Icons.info_outline,
                    title: context.tr('about'),
                    subtitle: context.tr('about_sub'),
                    onTap: onAbout,
                  ),
                  10,
                ),
                _staggerEntry(SizedBox(height: 10), 11),
                _staggerEntry(
                  AppButton(label: context.tr('sign_out'), onPressed: onSignOut),
                  12,
                ),
              ],
            );
          }

          Widget _staggerEntry(Widget child, int index) {
            return child
                .animate(delay: Duration(milliseconds: index * 60))
                .fadeIn(duration: 300.ms)
                .slideY(begin: 0.05, end: 0, duration: 300.ms, curve: Curves.easeOutCubic);
          }
        }

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    super.key,
  });

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: AppTokens.inkOf(context), size: 24),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTokens.body),
                SizedBox(height: 2),
                Text(subtitle, style: AppTokens.caption),
              ],
            ),
          ),
          Icon(Icons.chevron_left, color: AppTokens.inkSoftOf(context)),
        ],
      ),
    );
  }
}

class _WorkspaceSettings extends ConsumerStatefulWidget {
  final Workspace workspace;
  final VoidCallback onBack;

  _WorkspaceSettings({required this.workspace, required this.onBack});

  @override
  ConsumerState<_WorkspaceSettings> createState() => _WorkspaceSettingsState();
}

class _WorkspaceSettingsState extends ConsumerState<_WorkspaceSettings> {
  final _rateController = TextEditingController();
  bool _savingRate = false;

  Future<void> _copyInvite() async {
    await Clipboard.setData(ClipboardData(text: widget.workspace.inviteCode));
    _message(context.tr('copied_invite'));
  }

  Future<void> _shareInvite() async {
    await SharePlus.instance.share(
      ShareParams(
        text: context.tr('share_invite_text', {'code': widget.workspace.inviteCode}),
      ),
    );
  }

  Future<void> _deleteWorkspace() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('delete_workspace_title')),
        content: Text(
          context.tr('delete_workspace_body'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('delete_confirm')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await deleteWorkspace(widget.workspace.id);
      ref.read(selectedWorkspaceIdProvider.notifier).state = null;
      persistSelectedWorkspace(null);
      if (mounted) context.go('/workspaces');
    } catch (error) {
          _message(context.tr('err_delete_ws_detail', {'error': error.toString()}));
        }
      }

      Future<void> _resetSpaceData() async {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(context.tr('clear_space_data_confirm_title')),
            content: Text(context.tr('clear_space_data_confirm_body')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(context.tr('cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  context.tr('clear_space_data'),
                  style: TextStyle(color: Colors.orange),
                ),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        try {
          await resetWorkspaceData(widget.workspace.id);
          ref.invalidate(operationsProvider);
                    ref.invalidate(selectedWorkspaceProvider);
                    ref.invalidate(workspaceSettingsCategoriesProvider(widget.workspace.id));
          if (mounted) _message(context.tr('clear_space_data_success'));
        } catch (error) {
          _message(context.tr('err_delete_ws_detail', {'error': error.toString()}));
        }
      }

  void _showInviteHelp() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('add_member')),
        content: Text(
          context.tr('add_member_body', {'code': widget.workspace.inviteCode}),
        ),
        actions: [
          TextButton(onPressed: _copyInvite, child: Text(context.tr('auto_053'))),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('done')),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _rateController.text = widget.workspace.exchangeRate.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _rateController.dispose();
    super.dispose();
  }

  Future<void> _saveRate() async {
    final rate = double.tryParse(_rateController.text.replaceAll(',', '.'));
    if (rate == null || rate <= 0) {
      _message(context.tr('exchange_invalid'));
      return;
    }
    setState(() => _savingRate = true);
    try {
      await updateWorkspaceExchangeRate(
        workspaceId: widget.workspace.id,
        exchangeRate: rate,
      );
      ref.invalidate(selectedWorkspaceProvider);
      _message(context.tr('exchange_saved'));
    } catch (error) {
      _message(context.tr('err_save_rate_detail', {'error': error.toString()}));
    } finally {
      if (mounted) setState(() => _savingRate = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleAsync = ref.watch(
      currentWorkspaceRoleProvider(widget.workspace.id),
    );
    final membersAsync = ref.watch(
      workspaceMembersProvider(widget.workspace.id),
    );
    final role = roleAsync.valueOrNull ?? WorkspaceRole.member;
    final canManage = role == WorkspaceRole.owner;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _SubHeader(title: context.tr('my_workspace'), onBack: widget.onBack),
        GlassCard(
          strong: true,
          raised: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.workspace.icon, style: TextStyle(fontSize: 36)),
              SizedBox(height: 10),
              Text(widget.workspace.name, style: AppTokens.h1),
              SizedBox(height: 4),
              Text(context.tr('role_you', {'role': _roleLabel(context, role)}), style: AppTokens.caption),
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTokens.fillTrack,
                  borderRadius: BorderRadius.circular(AppTokens.rField),
                ),
                child: Row(
                  children: [
                    Icon(Icons.key_outlined, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.tr('invite_code_detail', {'code': widget.workspace.inviteCode}),
                        style: AppTokens.body,
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('copy_invite'),
                      onPressed: _copyInvite,
                      icon: Icon(Icons.copy_outlined, size: 18),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _showInviteHelp,
                      icon: Icon(Icons.person_add_alt_outlined),
                      label: Text(context.tr('add_via_code')),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _shareInvite,
                      icon: Icon(Icons.share_outlined),
                      label: Text(context.tr('share_code')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 18),
        Text(context.tr('members'), style: AppTokens.h1),
        SizedBox(height: 8),
        membersAsync.when(
          loading: () => _InlineLoading(),
          error: (error, _) => _InlineError(error: error),
          data: (members) => Column(
            children: members
                .map(
                  (member) => _MemberCard(
                    member: member,
                    canManage:
                        canManage && member.userId != widget.workspace.ownerId,
                    onTap: () => showMemberProfileSheet(
                      context: context,
                      member: member,
                      workspaceId: widget.workspace.id,
                    ),
                    onRoleChanged: (value) => _changeRole(member, value),
                    onRemove: () => _removeMember(member),
                  ),
                )
                .toList(),
          ),
        ),
        SizedBox(height: 10),
        Text(context.tr('exchange_rate'), style: AppTokens.h1),
        SizedBox(height: 8),
        GlassCard(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('exchange_label'), style: AppTokens.body),
              SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _rateController,
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textAlign: TextAlign.right,
                      enabled: canManage,
                      decoration: InputDecoration(suffixText: '₺'),
                    ),
                  ),
                  SizedBox(width: 10),
                  SizedBox(
                    width: 108,
                    child: AppButton(
                      label: _savingRate ? '...' : context.tr('save'),
                      onPressed: canManage && !_savingRate ? _saveRate : null,
                    ),
                  ),
                ],
              ),
              if (!canManage) ...[
                SizedBox(height: 8),
                Text(
                  context.tr('exchange_owner_only'),
                  style: AppTokens.caption,
                ),
              ],
            ],
          ),
        ),
        if (canManage) ...[
                  SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _resetSpaceData,
                    icon: Icon(Icons.cleaning_services_outlined),
                    label: Text(context.tr('clear_space_data')),
                  ),
                  SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _deleteWorkspace,
                    icon: Icon(Icons.delete_forever_outlined),
                    label: Text(context.tr('delete_workspace')),
                  ),
                ],
      ],
    );
  }

  Future<void> _changeRole(WorkspaceMember member, WorkspaceRole role) async {
    try {
      await updateWorkspaceMemberRole(
        workspaceId: widget.workspace.id,
        userId: member.userId,
        role: role,
      );
      ref.invalidate(workspaceMembersProvider(widget.workspace.id));
      _message(context.tr('auto_054'));
    } catch (error) {
      _message(context.tr('err_update_role', {'error': error.toString()}));
    }
  }

  Future<void> _removeMember(WorkspaceMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('auto_055')),
        content: Text(context.tr('auto_056')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('remove')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await removeWorkspaceMember(
        workspaceId: widget.workspace.id,
        userId: member.userId,
      );
      ref.invalidate(workspaceMembersProvider(widget.workspace.id));
      _message(context.tr('auto_058'));
    } catch (error) {
      _message(context.tr('err_remove_member', {'error': error.toString()}));
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _MemberCard extends StatelessWidget {
  final WorkspaceMember member;
  final bool canManage;
  final VoidCallback onTap;
  final ValueChanged<WorkspaceRole> onRoleChanged;
  final VoidCallback onRemove;

  _MemberCard({
    required this.member,
    required this.canManage,
    required this.onTap,
    required this.onRoleChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = member.displayName?.trim().isNotEmpty == true
        ? member.displayName!.trim()
        : (member.email?.trim().isNotEmpty == true
            ? member.email!.trim()
            : context.tr('member_unknown'));
    final email = member.email?.trim();
    return GlassCard(
      key: ValueKey('member-card-${member.userId}'),
      onTap: onTap,
      margin: EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppTokens.inkOf(context),
            foregroundColor: AppTokens.bgOf(context),
            child: Icon(Icons.person_outline, size: 20),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(displayName, style: AppTokens.body),
                if (email != null && email.isNotEmpty && email != displayName)
                  Text(email, style: AppTokens.caption),
                Text(
                  context.tr('member_joined_date', {'date': _date(member.joinedAt)}),
                  style: AppTokens.caption,
                ),
              ],
            ),
          ),
          if (canManage)
            SizedBox(
              width: 104,
              child: DropdownButton<WorkspaceRole>(
                value: member.role,
                isExpanded: true,
                underline: SizedBox.shrink(),
                onChanged: (value) {
                  if (value != null) onRoleChanged(value);
                },
                items: WorkspaceRole.values
                    .where((role) => role != WorkspaceRole.owner)
                    .map(
                      (role) => DropdownMenuItem(
                        value: role,
                        child: Text(_roleLabel(context, role), style: AppTokens.caption),
                      ),
                    )
                    .toList(),
              ),
            )
          else
            Text(_roleLabel(context, member.role), style: AppTokens.caption),
          if (canManage)
            IconButton(
              tooltip: context.tr('auto_059'),
              onPressed: onRemove,
              icon: Icon(Icons.person_remove_outlined, size: 20),
            ),
        ],
      ),
    );
  }
}

class _CategoriesSettings extends ConsumerStatefulWidget {
  final Workspace workspace;
  final VoidCallback onBack;

  _CategoriesSettings({required this.workspace, required this.onBack});

  @override
  ConsumerState<_CategoriesSettings> createState() =>
      _CategoriesSettingsState();
}

class _CategoriesSettingsState extends ConsumerState<_CategoriesSettings> {
  Future<void> _addCategory() async {
    final categories = await ref.read(
      workspaceSettingsCategoriesProvider(widget.workspace.id).future,
    );
    if (!mounted) return;
    final result = await showDialog<_CategoryDraft>(
      context: context,
      builder: (_) => _CategoryDialog(
        parents: categories
            .where(
              (category) =>
                  category.parentId == null && category.type == TxType.expense,
            )
            .toList(),
      ),
    );
    if (result == null) return;
    try {
      await insertWorkspaceCategory(
        workspaceId: widget.workspace.id,
        name: result.name,
        icon: result.icon,
        type: result.type,
        budget: result.budget,
        parentId: result.parentId,
      );
      ref.invalidate(workspaceSettingsCategoriesProvider(widget.workspace.id));
      _message(context.tr('auto_060'));
    } catch (error) {
      _message(context.tr('err_add_cat_detail', {'error': error.toString()}));
    }
  }

  Future<void> _editCategory(Category category) async {
    final categories = await ref.read(
      workspaceSettingsCategoriesProvider(widget.workspace.id).future,
    );
    if (!mounted) return;
    final result = await showDialog<_CategoryDraft>(
      context: context,
      builder: (_) => _CategoryDialog(
        initial: category,
        parents: categories
            .where(
              (item) =>
                  item.parentId == null &&
                  item.type == TxType.expense &&
                  item.id != category.id,
            )
            .toList(),
      ),
    );
    if (result == null) return;
    try {
      await updateWorkspaceCategory(
        categoryId: category.id,
        name: result.name,
        icon: result.icon,
        type: result.type,
        budget: result.budget,
        parentId: result.parentId,
      );
      ref.invalidate(workspaceSettingsCategoriesProvider(widget.workspace.id));
      _message(context.tr('auto_061'));
    } catch (error) {
      _message(context.tr('err_update_cat', {'error': error.toString()}));
    }
  }

  Future<void> _deleteCategory(Category category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('delete_cat_confirm', {'name': category.name})),
        content: Text(context.tr('auto_062')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await deleteWorkspaceCategory(category.id);
      ref.invalidate(workspaceSettingsCategoriesProvider(widget.workspace.id));
      _message(context.tr('auto_063'));
    } catch (error) {
      _message(context.tr('err_delete_cat', {'error': error.toString()}));
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(
      workspaceSettingsCategoriesProvider(widget.workspace.id),
    );
    final roleAsync = ref.watch(
      currentWorkspaceRoleProvider(widget.workspace.id),
    );
    final canManage =
        roleAsync.valueOrNull == WorkspaceRole.owner ||
        roleAsync.valueOrNull == WorkspaceRole.manager;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _SubHeader(
          title: context.tr('categories'),
          onBack: widget.onBack,
          action: canManage
              ? IconButton(
                  tooltip: context.tr('auto_064'),
                  onPressed: _addCategory,
                  icon: Icon(Icons.add_circle_outline),
                )
              : null,
        ),
        if (!canManage)
          Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              context.tr('auto_065'),
              style: AppTokens.caption,
            ),
          ),
        categoriesAsync.when(
          loading: () => _InlineLoading(),
          error: (error, _) => _InlineError(error: error),
          data: (categories) {
            if (categories.isEmpty) {
              return _EmptyState(label: context.tr('auto_066'));
            }
            final expenses = categories
                .where((category) => category.type == TxType.expense)
                .toList();
            final incomes = categories
                .where((category) => category.type == TxType.income)
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (expenses.isNotEmpty) ...[
                  Text(context.tr('filter_expense'), style: AppTokens.h1),
                  SizedBox(height: 8),
                  ...expenses.map(
                    (category) => _CategoryCard(
                      category: category,
                      canManage: canManage,
                      onEdit: () => _editCategory(category),
                      onDelete: () => _deleteCategory(category),
                    ),
                  ),
                ],
                if (incomes.isNotEmpty) ...[
                  SizedBox(height: 10),
                  Text(context.tr('income_short'), style: AppTokens.h1),
                  SizedBox(height: 8),
                  ...incomes.map(
                    (category) => _CategoryCard(
                      category: category,
                      canManage: canManage,
                      onEdit: () => _editCategory(category),
                      onDelete: () => _deleteCategory(category),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final Category category;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  _CategoryCard({
    required this.category,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      key: ValueKey('category-settings-${category.id}'),
      margin: EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Text(category.icon, style: TextStyle(fontSize: 26)),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(category.name, style: AppTokens.body),
                Text(
                  category.type == TxType.expense && category.budget > 0
                      ? context.tr('budget_detail', {'amount': _money(category.budget)})
                      : context.tr('auto_067'),
                  style: AppTokens.caption,
                ),
              ],
            ),
          ),
          if (canManage)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: context.tr('edit_category'),
                  onPressed: onEdit,
                  icon: Icon(Icons.edit_outlined, size: 20),
                ),
                IconButton(
                  tooltip: context.tr('auto_069'),
                  onPressed: onDelete,
                  icon: Icon(Icons.delete_outline, size: 21),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CategoryDraft {
  final String name;
  final String icon;
  final TxType type;
  final double budget;
  final String? parentId;

  _CategoryDraft({
    required this.name,
    required this.icon,
    required this.type,
    required this.budget,
    this.parentId,
  });
}

class _CategoryDialog extends StatefulWidget {
  final Category? initial;
  final List<Category> parents;

  _CategoryDialog({this.initial, this.parents = const []});

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final TextEditingController _name;
  late final TextEditingController _icon;
  late final TextEditingController _budget;
  late TxType _type;
  String? _parentId;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _name = TextEditingController(text: initial?.name);
    _icon = TextEditingController(text: initial?.icon ?? '📦');
    _budget = TextEditingController(text: initial?.budget.toString() ?? '0');
    _type = initial?.type ?? TxType.expense;
    _parentId = initial?.parentId;
  }

  @override
  void dispose() {
    _name.dispose();
    _icon.dispose();
    _budget.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? context.tr('auto_070') : context.tr('edit_category')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              textAlign: TextAlign.right,
              decoration: InputDecoration(labelText: context.tr('field_name')),
            ),
            TextField(
              controller: _icon,
              textAlign: TextAlign.center,
              decoration: InputDecoration(labelText: context.tr('auto_071')),
            ),
            TextField(
              controller: _budget,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: context.tr('auto_072')),
            ),
            SizedBox(height: 8),
            DropdownButton<TxType>(
              value: _type,
              isExpanded: true,
              onChanged: (value) => setState(() {
                _type = value ?? TxType.expense;
                if (_type == TxType.income) _parentId = null;
              }),
              items: [
                DropdownMenuItem(value: TxType.expense, child: Text(context.tr('filter_expense'))),
                DropdownMenuItem(value: TxType.income, child: Text(context.tr('income_short'))),
              ],
            ),
            if (_type == TxType.expense && widget.parents.isNotEmpty)
              DropdownButton<String?>(
                value: _parentId,
                isExpanded: true,
                hint: Text(context.tr('auto_073')),
                onChanged: (value) => setState(() => _parentId = value),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(context.tr('auto_074')),
                  ),
                  ...widget.parents.map(
                    (parent) => DropdownMenuItem<String?>(
                      value: parent.id,
                      child: Text('${parent.icon} ${parent.name}'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('cancel')),
        ),
        TextButton(
          onPressed: () {
            final name = _name.text.trim();
            final budget =
                double.tryParse(_budget.text.replaceAll(',', '.')) ?? 0;
            if (name.isEmpty) return;
            Navigator.pop(
              context,
              _CategoryDraft(
                name: name,
                icon: _icon.text.trim().isEmpty ? '📦' : _icon.text.trim(),
                type: _type,
                budget: budget,
                parentId: _type == TxType.expense ? _parentId : null,
              ),
            );
          },
          child: Text(widget.initial == null ? context.tr('auto_091') : context.tr('save')),
        ),
      ],
    );
  }
}

class _SubHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final Widget? action;

  _SubHeader({required this.title, required this.onBack, this.action});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onBack,
          icon: Icon(Icons.arrow_forward_ios, size: 18),
        ),
        Expanded(child: Text(title, style: AppTokens.h1)),
        action ?? SizedBox(width: 48),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final Object error;
  _ErrorState({required this.error});

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      context.tr('err_load_settings', {'error': error.toString()}),
      textAlign: TextAlign.center,
      style: AppTokens.body,
    ),
  );
}

class _NoWorkspaceState extends StatelessWidget {
  _NoWorkspaceState();

  @override
  Widget build(BuildContext context) =>
      Center(child: Text(context.tr('auto_075'), style: AppTokens.body));
}

class _InlineLoading extends StatelessWidget {
  _InlineLoading();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: CircularProgressIndicator()),
  );
}

class _InlineError extends StatelessWidget {
  final Object error;
  _InlineError({required this.error});

  @override
  Widget build(BuildContext context) =>
      Text(context.tr('err_load_generic', {'error': error.toString()}), style: AppTokens.caption);
}

class _EmptyState extends StatelessWidget {
  final String label;
  _EmptyState({required this.label});

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Center(child: Text(label, style: AppTokens.caption)),
  );
}

String _roleLabel(BuildContext context, WorkspaceRole role) => switch (role) {
  WorkspaceRole.owner => context.tr('role_owner'),
  WorkspaceRole.manager => context.tr('auto_031'),
  WorkspaceRole.member => context.tr('role_member'),
};

String _money(double amount) =>
    amount.toStringAsFixed(amount == amount.roundToDouble() ? 0 : 2);

String _date(DateTime date) => '${date.day}/${date.month}/${date.year}';