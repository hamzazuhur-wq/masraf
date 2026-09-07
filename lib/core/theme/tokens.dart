/// Baytna — Design Tokens (مونوكروم / Baytna Mono)
/// المصدر: DESIGN.md — لا ألوان زاهية، فقط أبيض/رمادي/أسود.
/// القاعدة: قيمة واحدة تغيّر كل المشروع عبر Theme (light/dark)
library;

import 'package:flutter/material.dart';

class AppTokens {
  // ===== Colors (Monochrome) — Light =====
  static const Color bg = Color(0xFFF4F4F2); // أوف-وايت
  static const Color ink = Color(0xFF0A0A0A); // أسود صلب (نص/أزرار)
  static const Color inkSoft = Color(0xFF6B6B6B); // ثانوي
  static const Color hairline = Color(0x1A0A0A0A); // حدود الحقول 8%
  static const Color fillTrack = Color(0x120A0A0A); // تعبئة الشريط 7%

  // Glass / Liquid Glass-inspired surfaces — Light
  static const Color glassFill = Color(0x73FFFFFF); // 45%
  static const Color glassFillStrong = Color(0x8CFFFFFF); // 55%
  static const Color glassBorder = Color(0xD9FFFFFF); // 85% glossy rim
  static const Color glassInnerHighlight = Color(0x66FFFFFF);
  static const double glassBlur = 18;
  static const double modalBlur = 24;

  // Tonal surfaces — Light
  static const Color contentSurface = Color(0xE6FFFFFF);
  static const Color canvasShade = Color(0xFFECECEA);

  // Shadows
  static const List<BoxShadow> softShadow = [
    BoxShadow(color: Color(0x0F0A0A0A), blurRadius: 30, offset: Offset(0, 8)),
  ];
  static const List<BoxShadow> glassShadow = [
    BoxShadow(color: Color(0x120A0A0A), blurRadius: 12, offset: Offset(0, 4)),
    BoxShadow(color: Color(0x0A0A0A0A), blurRadius: 3, offset: Offset(0, 1)),
  ];
  static const List<BoxShadow> compactShadow = [
    BoxShadow(color: Color(0x140A0A0A), blurRadius: 8, offset: Offset(0, 3)),
    BoxShadow(color: Color(0x080A0A0A), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const List<BoxShadow> raisedShadow = [
    BoxShadow(color: Color(0x1A0A0A0A), blurRadius: 26, offset: Offset(0, 9)),
    BoxShadow(color: Color(0x120A0A0A), blurRadius: 7, offset: Offset(0, 2)),
  ];
  static const List<BoxShadow> modalShadow = [
    BoxShadow(color: Color(0x290A0A0A), blurRadius: 64, offset: Offset(0, 28)),
    BoxShadow(color: Color(0x1A0A0A0A), blurRadius: 20, offset: Offset(0, 8)),
  ];

  // ===== Radius / Spacing =====
  static const double rCard = 22;
  static const double rField = 14;
  static const double rCircle = 999;
  static const double pad = 16;
  static const double gap = 12;

  // ===== Typography — بدون لون ثابت (اللون يجي من Theme) =====
  static const String font = 'Tajawal';
  static const TextStyle display = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w800,
    fontSize: 34,
    letterSpacing: -1.2,
  );
  static const TextStyle h1 = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w800,
    fontSize: 24,
    letterSpacing: -0.6,
  );
  static const TextStyle body = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w500,
    fontSize: 15,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w400,
    fontSize: 13,
  );

  // ===== Dark mode bases =====
  static const Color bgDark = Color(0xFF0A0A0A);
  static const Color inkDark = Color(0xFFF4F4F2);
  static const Color inkSoftDark = Color(0xFF9A9A9A);
  static const Color hairlineDark = Color(0x33F4F4F2); // 20%
  static const Color fillTrackDark = Color(0x1AF4F4F2);
  static const Color glassFillDark = Color(0x4DF4F4F2); // 30%
  static const Color glassFillStrongDark = Color(0x66F4F4F2); // 40%
  static const Color glassFillBottomDark = Color(0x33F4F4F2);
  static const Color glassFillStrongBottomDark = Color(0x4DF4F4F2);
  static const Color glassBorderDark = Color(0x66F4F4F2); // 40%
  static const Color contentSurfaceDark = Color(0xFF1A1A1A);
  static const Color canvasShadeDark = Color(0xFF1E1E1E);

  // ===== Helpers — قيمة واحدة تغيّر كل المشروع =====
  static bool isDark(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark;
  static Color bgOf(BuildContext ctx) => isDark(ctx) ? bgDark : bg;
  static Color inkOf(BuildContext ctx) => isDark(ctx) ? inkDark : ink;
  static Color inkSoftOf(BuildContext ctx) =>
      isDark(ctx) ? inkSoftDark : inkSoft;
  static Color hairlineOf(BuildContext ctx) =>
      isDark(ctx) ? hairlineDark : hairline;
  static Color glassFillOf(BuildContext ctx, {bool strong = false}) {
    final dark = isDark(ctx);
    if (strong) return dark ? glassFillStrongDark : glassFillStrong;
    return dark ? glassFillDark : glassFill;
  }

  static Color glassBorderOf(BuildContext ctx) =>
      isDark(ctx) ? glassBorderDark : glassBorder;
}