import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../theme/tokens.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final bool strong;
  final bool raised;

  const GlassCard({
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.strong = false,
    this.raised = false,
    super.key,
  });

  @override
  Widget build(BuildContext ctx) {
    final radius = BorderRadius.circular(AppTokens.rCard);
    final isDark = Theme.of(ctx).brightness == Brightness.dark;
    final fillTop = strong
        ? (isDark ? AppTokens.glassFillStrongDark : AppTokens.glassFillStrong)
        : (isDark ? AppTokens.glassFillDark : AppTokens.glassFill);
    final fillBottom = strong
        ? (isDark ? AppTokens.glassFillStrongBottomDark : const Color(0x66FFFFFF))
        : (isDark ? AppTokens.glassFillBottomDark : const Color(0x4DFFFFFF));

    final surface = Padding(
      padding: margin ?? const EdgeInsets.all(AppTokens.pad),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: raised ? AppTokens.raisedShadow : AppTokens.glassShadow,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(
              sigmaX: AppTokens.glassBlur,
              sigmaY: AppTokens.glassBlur,
            ),
            child: Container(
              padding: padding ?? const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [fillTop, fillBottom],
                ),
                border: Border.all(
                  color: isDark ? AppTokens.glassBorderDark : AppTokens.glassBorder,
                  width: raised ? 1.4 : 1.2,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );

    if (onTap == null) return surface;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: radius, onTap: onTap, child: surface),
    );
  }
}