/// نظام الحركة الموحّد لبيتنا — iOS-style springs.
///
/// كل الحركات في التطبيق تمر من هنا عشان نحافظ على لغة حركة واحدة:
/// فيزيائية، ناعمة، بلمسة overshoot خفيفة — مثل Linear و iOS 17/18.
/// الـ old-style (ease curves) مو مقبول هنا.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// منحنى spring بتجاوز خفيف (underdamped) — يمر فوق 1.0 ثم يستقر.
/// هذا يحاكي شعور iOS: الشيء "يُطلق" فيتجاوز هدفه قليلاً ويعود ليستقر.
class SpringOvershootCurve extends Curve {
  const SpringOvershootCurve({
    this.overshoot = 0.06,
    this.tension = 5.2,
  });

  /// مقدار التجاوز فوق القيمة النهائية (0.06 = 6%).
  final double overshoot;

  /// شدّ الارتجاع — أكبر = ارتداد أسرع.
  final double tension;

  @override
  double transformInternal(double t) {
    if (t <= 0) return 0;
    if (t >= 1) return 1;
    // معادلة تخميد جيبية: ترتفع، تتجاوز قليلاً، ثم تستقر عند 1.
    final decay = math.exp(-tension * t);
    final wave = math.sin(t * math.pi * 2.2);
    return 1.0 - decay * (1.0 + overshoot * wave);
  }
}

/// حركة مركزية لكل أنماط البيتنا.
class MotionTheme {
  MotionTheme._();

  // ---------------------------------------------------------------------------
  // التوقيتات
  // ---------------------------------------------------------------------------

  /// مدة انتقال الصفحة (push).
  static const Duration pageTransitionDuration = Duration(milliseconds: 320);

  /// مدة رجوع الصفحة (pop).
  static const Duration pageReverseDuration = Duration(milliseconds: 240);

  /// مدة فتح الـ bottom sheet.
  static const Duration sheetTransitionDuration = Duration(milliseconds: 300);

  /// مدة الـ micro-interactions (ضغط زر، tap على عنصر).
  static const Duration quickInteractionDuration = Duration(milliseconds: 160);

  /// مدة فتح الـ dialog.
  static const Duration dialogTransitionDuration = Duration(milliseconds: 200);

  // ---------------------------------------------------------------------------
  // المنحنيات (springs)
  // ---------------------------------------------------------------------------

  /// Spring خفيف للانتقالات بين الصفحات — push/pop.
  static Curve pageSpringCurve() =>
      const SpringOvershootCurve(overshoot: 0.04, tension: 5.5);

  /// Spring للـ bottom sheets — يطلع شوي فوق المستهدف ثم يستقر.
  static Curve sheetSlideCurve() =>
      const SpringOvershootCurve(overshoot: 0.08, tension: 4.5);

  /// Spring للـ dialogs — fade + scale خفيف.
  static Curve dialogFadeCurve() =>
      const SpringOvershootCurve(overshoot: 0.02, tension: 6.0);

  /// Soft fade قريب من easeOutCubic — للدخول السريع.
  static Curve fadeCurve() => Curves.easeOutCubic;

  // ---------------------------------------------------------------------------
  // القيم
  // ---------------------------------------------------------------------------

  /// التأخير بين عناصر القوائم المتتابعة (staggered entry).
  static const double listStaggerDelayMs = 50;

  /// حجم العنصر عند الضغط (pressed).
  static const double pressScaleDown = 0.97;

  /// حجم العنصر عند الإفلات (rest).
  static const double pressScaleUp = 1.0;

  // ---------------------------------------------------------------------------
  // مساعدات جاهزة
  // ---------------------------------------------------------------------------

  /// Curve واحد للـ fade + scale في نفس الانتقال.
  static Curve fadeScaleCurve() => Curves.easeOutBack;
}