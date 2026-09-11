/// Baytna — App Theme (مونوكروم + RTL + Tajawal)
/// قيمة واحدة ThemeMode تغيّر كل الألوان — light ↔ dark انقلاب كامل
library;

import 'package:flutter/material.dart';

import 'tokens.dart';
import '../motion/motion_theme.dart';

class AppTheme {
  static ThemeData light() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppTokens.bg,
        fontFamily: AppTokens.font,
        primaryColor: AppTokens.ink,
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            TargetPlatform.android: _SpringPageTransitionsBuilder(),
            TargetPlatform.iOS: _SpringPageTransitionsBuilder(),
            TargetPlatform.windows: _SpringPageTransitionsBuilder(),
            TargetPlatform.linux: _SpringPageTransitionsBuilder(),
            TargetPlatform.macOS: _SpringPageTransitionsBuilder(),
          },
        ),
        colorScheme: const ColorScheme.light(
          primary: AppTokens.ink,
          onPrimary: AppTokens.bg,
          surface: AppTokens.bg,
          onSurface: AppTokens.ink,
          surfaceContainerHighest: AppTokens.contentSurface,
          outline: AppTokens.hairline,
          outlineVariant: AppTokens.fillTrack,
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(
              fontFamily: AppTokens.font,
              fontWeight: FontWeight.w800,
              fontSize: 34,
              letterSpacing: -1.2,
              color: AppTokens.ink),
          headlineMedium: TextStyle(
              fontFamily: AppTokens.font,
              fontWeight: FontWeight.w800,
              fontSize: 24,
              letterSpacing: -0.6,
              color: AppTokens.ink),
          bodyMedium: TextStyle(
              fontFamily: AppTokens.font,
              fontWeight: FontWeight.w500,
              fontSize: 15,
              color: AppTokens.ink),
          labelSmall: TextStyle(
              fontFamily: AppTokens.font,
              fontWeight: FontWeight.w400,
              fontSize: 13,
              color: AppTokens.inkSoft),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          foregroundColor: AppTokens.ink,
          titleTextStyle: TextStyle(
              fontFamily: AppTokens.font,
              fontWeight: FontWeight.w800,
              fontSize: 24,
              color: AppTokens.ink),
        ),
        cardTheme: CardThemeData(
          color: AppTokens.glassFill,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.rCard),
            side: BorderSide(color: AppTokens.glassBorder, width: 1),
          ),
        ),
        dividerColor: AppTokens.hairline,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTokens.ink,
            foregroundColor: AppTokens.bg,
            disabledBackgroundColor: AppTokens.inkSoft,
            disabledForegroundColor: AppTokens.bg,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTokens.rField),
            ),
            textStyle: const TextStyle(
                fontFamily: AppTokens.font,
                fontWeight: FontWeight.w700,
                fontSize: 16),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTokens.ink,
            side: BorderSide(color: AppTokens.hairline),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.rField)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppTokens.glassFill,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.rField),
            borderSide: const BorderSide(color: AppTokens.hairline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.rField),
            borderSide: const BorderSide(color: AppTokens.hairline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.rField),
            borderSide: const BorderSide(color: AppTokens.ink, width: 1.2),
          ),
          hintStyle:
              const TextStyle(fontFamily: AppTokens.font, color: AppTokens.inkSoft),
          labelStyle: const TextStyle(color: AppTokens.ink),
        ),
        iconTheme: const IconThemeData(color: AppTokens.ink),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppTokens.bg,
          selectedItemColor: AppTokens.ink,
          unselectedItemColor: AppTokens.inkSoft,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.transparent,
          modalBackgroundColor: Colors.transparent,
        ),
      );

  static ThemeData dark() => ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppTokens.bgDark,
          fontFamily: AppTokens.font,
          primaryColor: AppTokens.inkDark,
          pageTransitionsTheme: PageTransitionsTheme(
            builders: {
              TargetPlatform.android: _SpringPageTransitionsBuilder(),
              TargetPlatform.iOS: _SpringPageTransitionsBuilder(),
              TargetPlatform.windows: _SpringPageTransitionsBuilder(),
              TargetPlatform.linux: _SpringPageTransitionsBuilder(),
              TargetPlatform.macOS: _SpringPageTransitionsBuilder(),
            },
          ),
        colorScheme: const ColorScheme.dark(
          primary: AppTokens.inkDark,
          onPrimary: AppTokens.bgDark,
          surface: AppTokens.bgDark,
          onSurface: AppTokens.inkDark,
          surfaceContainerHighest: AppTokens.contentSurfaceDark,
          outline: AppTokens.hairlineDark,
          outlineVariant: AppTokens.fillTrackDark,
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(
              fontFamily: AppTokens.font,
              fontWeight: FontWeight.w800,
              fontSize: 34,
              letterSpacing: -1.2,
              color: AppTokens.inkDark),
          headlineMedium: TextStyle(
              fontFamily: AppTokens.font,
              fontWeight: FontWeight.w800,
              fontSize: 24,
              letterSpacing: -0.6,
              color: AppTokens.inkDark),
          bodyMedium: TextStyle(
              fontFamily: AppTokens.font,
              fontWeight: FontWeight.w500,
              fontSize: 15,
              color: AppTokens.inkDark),
          labelSmall: TextStyle(
              fontFamily: AppTokens.font,
              fontWeight: FontWeight.w400,
              fontSize: 13,
              color: AppTokens.inkSoftDark),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          foregroundColor: AppTokens.inkDark,
          titleTextStyle: TextStyle(
              fontFamily: AppTokens.font,
              fontWeight: FontWeight.w800,
              fontSize: 24,
              color: AppTokens.inkDark),
        ),
        cardTheme: CardThemeData(
          color: AppTokens.glassFillDark,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.rCard),
            side: BorderSide(color: AppTokens.glassBorderDark, width: 1),
          ),
        ),
        dividerColor: AppTokens.hairlineDark,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTokens.inkDark,
            foregroundColor: AppTokens.bgDark,
            disabledBackgroundColor: AppTokens.inkSoftDark,
            disabledForegroundColor: AppTokens.bgDark,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTokens.rField),
            ),
            textStyle: const TextStyle(
                fontFamily: AppTokens.font,
                fontWeight: FontWeight.w700,
                fontSize: 16),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTokens.inkDark,
            side: BorderSide(color: AppTokens.hairlineDark),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.rField)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppTokens.glassFillDark,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.rField),
            borderSide: const BorderSide(color: AppTokens.hairlineDark),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.rField),
            borderSide: const BorderSide(color: AppTokens.hairlineDark),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.rField),
            borderSide: const BorderSide(color: AppTokens.inkDark, width: 1.2),
          ),
          hintStyle: const TextStyle(
              fontFamily: AppTokens.font, color: AppTokens.inkSoftDark),
          labelStyle: const TextStyle(color: AppTokens.inkDark),
        ),
        iconTheme: const IconThemeData(color: AppTokens.inkDark),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppTokens.bgDark,
          selectedItemColor: AppTokens.inkDark,
          unselectedItemColor: AppTokens.inkSoftDark,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
                  backgroundColor: Colors.transparent,
                  modalBackgroundColor: Colors.transparent,
                ),
              );
        }

        /// محوّل انتقال صفحة iOS-style — spring slide + fade + subtle scale.
        class _SpringPageTransitionsBuilder extends PageTransitionsBuilder {
          const _SpringPageTransitionsBuilder();

          @override
          Widget buildTransitions<T>(
            PageRoute<T> route,
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
            Widget child,
          ) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: MotionTheme.pageSpringCurve(),
              reverseCurve: MotionTheme.pageSpringCurve().flipped,
            );
            final isRtl = Directionality.of(context) == TextDirection.rtl;
            final offset = Offset(isRtl ? -0.06 : 0.06, 0.0);
            return SlideTransition(
              position: Tween<Offset>(begin: offset, end: Offset.zero).animate(curved),
              child: FadeTransition(
                opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.985, end: 1.0).animate(curved),
                  child: child,
                ),
              ),
            );
          }
        }