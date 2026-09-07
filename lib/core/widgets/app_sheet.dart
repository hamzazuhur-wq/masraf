import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../theme/tokens.dart';

class AppSheet extends StatelessWidget {
  final String? title;
  final Widget child;
  final VoidCallback? onClose;

  const AppSheet({this.title, required this.child, this.onClose, super.key});

  @override
  Widget build(BuildContext ctx) {
    final radius = const BorderRadius.vertical(
      top: Radius.circular(AppTokens.rCard),
    );
    final isDark = Theme.of(ctx).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: AppTokens.modalBlur,
          sigmaY: AppTokens.modalBlur,
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [Color(0x661A1A1A), Color(0x4D1A1A1A)]
                  : const [Color(0xB3FFFFFF), Color(0x8CFFFFFF)],
            ),
            border: Border(
              top: BorderSide(color: isDark ? AppTokens.glassBorderDark : AppTokens.glassBorder, width: 1.4),
            ),
            boxShadow: AppTokens.modalShadow,
          ),
          padding: EdgeInsets.only(
            top: 12,
            left: AppTokens.pad,
            right: AppTokens.pad,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).viewPadding.bottom + AppTokens.pad,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: (isDark ? AppTokens.inkSoftDark : AppTokens.inkSoft).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              if (title != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Text(title!, style: AppTokens.h1.copyWith(color: isDark ? AppTokens.inkDark : AppTokens.ink))),
                    if (onClose != null)
                      IconButton(
                        icon: Icon(Icons.close, color: isDark ? AppTokens.inkDark : AppTokens.ink),
                        onPressed: onClose,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              child,
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}