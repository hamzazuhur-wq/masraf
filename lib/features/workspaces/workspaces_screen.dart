/// شاشة المساحات — قائمة + إنشاء + انضمام بكود (مونوكروم)
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import '../../core/l10n/app_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/spatial_backdrop.dart';
import '../../data/remote/supabase_client.dart';
import '../../state/providers/workspace_providers.dart';

class WorkspacesScreen extends ConsumerStatefulWidget {
  const WorkspacesScreen({super.key});

  @override
  ConsumerState<WorkspacesScreen> createState() => _WorkspacesScreenState();
}

class _WorkspacesScreenState extends ConsumerState<WorkspacesScreen> {
  final _nameCtl = TextEditingController();
  final _codeCtl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _nameCtl.dispose();
    _codeCtl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
      final name = _nameCtl.text.trim();
      if (name.isEmpty) return;
      setState(() => _busy = true);

      // تأكيد الجلسة صالحة قبل العملية
      try {
        await auth.refreshSession();
      } catch (_) {}
      final session = auth.currentSession;
      if (session?.accessToken == null) {
        _showErr('الجلسة منتهية — سجّل دخول مرة ثانية');
        if (mounted) setState(() => _busy = false);
        return;
      }
      try {
        debugPrint('[WS_CREATE] name="$name"');
        // استخدم RPC آمن (يتجاوز RLS عبر SECURITY DEFINER)
        final res = await supabase.rpc(
          'create_workspace',
          params: {'p_name': name},
        );
        final rows = (res as List<dynamic>);
        debugPrint('[WS_CREATE] rpc rows=${rows.length}');
        if (rows.isEmpty) {
          _showErr('فشل إنشاء المساحة — حاول مرة ثانية');
          return;
        }
        final newRow = rows.first as Map<String, dynamic>;
        final newId = newRow['id'] as String;
        debugPrint('[WS_CREATE] newId=$newId');
        // اختار المساحة الجديدة فوراً واحفظها محلياً
        ref.read(selectedWorkspaceIdProvider.notifier).state = newId;
        await persistSelectedWorkspace(newId);
        _nameCtl.clear();
        if (mounted) Navigator.pop(context);
        // إعادة جلب القائمة
        ref.invalidate(workspacesProvider);
        if (mounted) context.go('/');
      } on PostgrestException catch (e, st) {
        debugPrint('[WS_CREATE] PostgrestException: ${e.code} ${e.message}');
        debugPrint(st.toString());
        _showErr(_friendlyPgError(e));
      } catch (e, st) {
        debugPrint('[WS_CREATE] error: $e');
        debugPrint(st.toString());
        _showErr('خطأ غير متوقع: $e');
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }

  Future<void> _join() async {
      final code = _codeCtl.text.trim();
      if (code.isEmpty) return;
      setState(() => _busy = true);
      try {
        await auth.refreshSession();
      } catch (_) {}
      try {
        // استخدم RPC آمن (يتجاوز RLS عبر SECURITY DEFINER)
        final res = await supabase.rpc(
          'join_via_invite',
          params: {'p_code': code},
        );
        final rows = (res as List<dynamic>);
        if (rows.isEmpty) {
          _showErr(context.tr('err_invalid_invite'));
          return;
        }
        final newRow = rows.first as Map<String, dynamic>;
        final newId = newRow['workspace_id'] as String;
        ref.read(selectedWorkspaceIdProvider.notifier).state = newId;
        await persistSelectedWorkspace(newId);
        _codeCtl.clear();
        if (mounted) Navigator.pop(context);
        ref.invalidate(workspacesProvider);
        if (mounted) context.go('/');
      } on PostgrestException catch (e, st) {
        debugPrint('[WS_JOIN] PostgrestException: ${e.code} ${e.message}');
        debugPrint(st.toString());
        _showErr(_friendlyPgError(e));
      } catch (e, st) {
        debugPrint('[WS_JOIN] error: $e');
        debugPrint(st.toString());
        _showErr('خطأ غير متوقع: $e');
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }

  String _friendlyPgError(PostgrestException e) {
      final m = e.message.toLowerCase();
      if (m.contains('invite_code') && m.contains('unique')) {
        return 'كود الدعوة مستخدم مسبقاً';
      }
      if (m.contains('duplicate')) return 'مكرر — جرّب اسم ثاني';
      if (m.contains('foreign key')) return 'الجلسة منتهية — سجّل دخول مرة ثانية';
      if (m.contains('row-level security') || m.contains('permission')) {
        return 'ما عندك صلاحية — جرّب تسجّل خروج ودخول مرة ثانية';
      }
      return e.message;
    }

  void _showErr(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(m),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openCreate() => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 280),
      reverseDuration: Duration(milliseconds: 200),
    ),
    backgroundColor: Colors.transparent,
    builder: (_) => AppSheet(
      title: context.tr('add_workspace_title'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nameCtl,
            textAlign: TextAlign.right,
            decoration: InputDecoration(
              hintText: context.tr('add_workspace_hint'),
            ),
          ),
          SizedBox(height: 16),
          AppButton(
            label: _busy ? '...' : context.tr('add_workspace_confirm'),
            onPressed: _busy ? null : _create,
          ),
        ],
      ),
    ),
  );

  void _openJoin() => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 280),
      reverseDuration: Duration(milliseconds: 200),
    ),
    backgroundColor: Colors.transparent,
    builder: (_) => AppSheet(
      title: context.tr('join_via_code'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _codeCtl,
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: context.tr('join_via_code_hint'),
            ),
          ),
          SizedBox(height: 16),
          AppButton(
            label: _busy ? '...' : context.tr('join_via_code_confirm'),
            onPressed: _busy ? null : _join,
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext ctx) {
    final wsAsync = ref.watch(workspacesProvider);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTokens.bgOf(ctx),
        appBar: AppBar(
                  title: Text(context.tr('workspaces_title'), style: AppTokens.h1),
                  leading: Navigator.canPop(context)
                      ? IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                          onPressed: () => Navigator.pop(context),
                        )
                      : null,
                ),
        body: SpatialBackdrop(
          child: wsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: Text(
                context.tr('err_generic', {'error': e.toString()}),
              ),
            ),
            data: (list) => Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Expanded(
                    child: list.isEmpty
                        ? Center(
                            child: Text(
                              context.tr('no_workspaces_hint'),
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView.builder(
                            itemCount: list.length,
                            itemBuilder: (_, i) {
                              final w = list[i];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: GlassCard(
                                  onTap: () {
                                    ref
                                        .read(
                                          selectedWorkspaceIdProvider.notifier,
                                        )
                                        .state = w.id;
                                    persistSelectedWorkspace(w.id);
                                    context.go('/');
                                  },
                                  child: Row(
                                    children: [
                                      Text(
                                        w.icon,
                                        style: const TextStyle(fontSize: 32),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(w.name, style: AppTokens.body),
                                            Text(
                                              context.tr(
                                                'code_detail',
                                                {'code': w.inviteCode},
                                              ),
                                              style: AppTokens.caption,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: context.tr('add_workspace_title'),
                          onPressed: _openCreate,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _openJoin,
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: AppTokens.hairlineOf(ctx),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            context.tr('join_via_code'),
                            style: TextStyle(color: AppTokens.inkOf(ctx)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}