/// شاشة تسجيل الدخول — Email OTP + Google (مونوكروم)
library;

import 'package:flutter/material.dart';
import '../../core/l10n/app_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/spatial_backdrop.dart';
import '../../data/remote/supabase_client.dart';

class LoginScreen extends ConsumerStatefulWidget {
  LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtl = TextEditingController();
  final _otpCtl = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _emailCtl.dispose();
    _otpCtl.dispose();
    super.dispose();
  }

  /// OTP Magic Link — يرسل الرابط على الإيميل، يستخدم deep link الرجوع
  /// لازم redirect URL مسجّل على Supabase: io.baytna.app://login-callback/
  Future<void> _sendOtp() async {
    final email = _emailCtl.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'فضلاً اكتب بريدك');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      await auth.signInWithOtp(
        email: email,
        emailRedirectTo: 'io.baytna.app://login-callback/',
        shouldCreateUser: true,
      );
      setState(() {
        _otpSent = true;
        _info = 'تم إرسال الرمز — افحص بريدك (بما فيها البريد المزعج)';
      });
    } on AuthException catch (e) {
      setState(() => _error = _friendlyError(e));
    } catch (e) {
      setState(() => _error = 'خطأ غير متوقع: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Verify الـ 6-digit code بدل magic link
  Future<void> _verifyOtp() async {
    final email = _emailCtl.text.trim();
    final token = _otpCtl.text.trim();
    if (token.isEmpty) {
      setState(() => _error = 'فضلاً اكتب الرمز');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      final response = await auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.email,
      );
      if (response.session != null && mounted) {
        context.go('/workspaces');
      }
    } on AuthException catch (e) {
      setState(() => _error = _friendlyError(e));
    } catch (e) {
      setState(() => _error = 'خطأ غير متوقع: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Google OAuth — يفتح Chrome Custom Tab، يرجع بـ code، main.dart يحوّله.
  /// لازم Supabase Auth → URL Configuration يحوي io.baytna.app://login-callback/
  Future<void> _google() async {
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      await auth.signInWithOAuth(
              OAuthProvider.google,
              redirectTo: 'io.baytna.app://login-callback/',
              authScreenLaunchMode: LaunchMode.inAppBrowserView,
            );
    } on AuthException catch (e) {
      setState(() => _error = _friendlyError(e));
    } catch (e) {
      setState(() => _error = 'خطأ غير متوقع: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// ترجمة رسائل Supabase للإنجليزي/العربي بشكل ودود
  String _friendlyError(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('rate limit')) return 'طلبات كثيرة، انتظر دقيقة';
    if (msg.contains('invalid') && msg.contains('email')) return 'بريد غير صحيح';
    if (msg.contains('token') || msg.contains('otp')) return 'رمز غير صحيح أو منتهي';
    if (msg.contains('redirect') || msg.contains('uri')) {
      return 'الرابط غير مسجّل على Supabase — راجع إعدادات Auth → Redirect URLs';
    }
    return e.message;
  }

  @override
  Widget build(BuildContext ctx) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTokens.bgOf(ctx),
        body: SpatialBackdrop(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: GlassCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(ctx.tr('app_name'), style: AppTokens.display),
                      SizedBox(height: 6),
                      Text(ctx.tr('app_subtitle'), style: AppTokens.caption),
                      SizedBox(height: 24),
                      if (!_otpSent) ...[
                        TextField(
                          controller: _emailCtl,
                          keyboardType: TextInputType.emailAddress,
                          textAlign: TextAlign.right,
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: InputDecoration(
                            hintText: ctx.tr('email_label'),
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        SizedBox(height: 12),
                        AppButton(
                          label: _loading ? '...' : ctx.tr('send_code'),
                          onPressed: _loading ? null : _sendOtp,
                        ),
                      ] else ...[
                        TextField(
                          controller: _otpCtl,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 8,
                          decoration: InputDecoration(
                            hintText: ctx.tr('code_label'),
                            counterText: '',
                          ),
                        ),
                        SizedBox(height: 12),
                        AppButton(
                          label: _loading ? '...' : ctx.tr('confirm'),
                          onPressed: _loading ? null : _verifyOtp,
                        ),
                        SizedBox(height: 8),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () => setState(() {
                                    _otpSent = false;
                                    _error = null;
                                    _info = null;
                                    _otpCtl.clear();
                                  }),
                          child: Text('تعديل الإيميل'),
                        ),
                      ],
                      SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _loading ? null : _google,
                        icon: Icon(
                          Icons.g_mobiledata,
                          color: AppTokens.inkOf(ctx),
                        ),
                        label: Text(
                          ctx.tr('continue_google'),
                          style: TextStyle(color: AppTokens.inkOf(ctx)),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: AppTokens.hairlineOf(ctx)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      if (_info != null) ...[
                        SizedBox(height: 12),
                        Text(
                          _info!,
                          style: TextStyle(
                            color: AppTokens.inkOf(ctx),
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (_error != null) ...[
                        SizedBox(height: 12),
                        Text(
                          _error!,
                          style: TextStyle(
                            color: Colors.red.shade400,
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}