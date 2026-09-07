/// خلفية مكانية مشتركة للغة Monochrome Spatial Glass.
/// الأشكال خلف الأسطح حتى ينتج الـ BackdropFilter عمقاً مرئياً.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class SpatialBackdrop extends StatelessWidget {
  final Widget child;
  final bool dimmed;

  const SpatialBackdrop({required this.child, this.dimmed = false, super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTokens.bgOf(context),
        gradient: RadialGradient(
          center: Alignment.topRight,
          radius: 1.25,
          colors: [AppTokens.canvasShade, AppTokens.bgOf(context)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -90,
            right: -70,
            child: _Orb(
              size: 300,
              color: AppTokens.inkSoftOf(context).withValues(alpha: 0.15),
            ),
          ),
          Positioned(
            top: 260,
            left: -140,
            child: _Orb(
              size: 330,
              color: AppTokens.inkOf(context).withValues(alpha: 0.08),
            ),
          ),
          Positioned(
            bottom: -150,
            right: 20,
            child: _Orb(
              size: 360,
              color: AppTokens.inkSoftOf(context).withValues(alpha: 0.11),
            ),
          ),
          if (dimmed) const ColoredBox(color: Color(0x330A0A0A)),
          child,
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  final double size;
  final Color color;

  const _Orb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}