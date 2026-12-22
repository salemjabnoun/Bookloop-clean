import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// BookLoop palette — "a palette borrowed from books".
class AppColors {
  AppColors._();

  // Core tokens from the design language slide.
  static const paper = Color(0xFFF5EDE0); // every screen starts here
  static const parchment = Color(0xFFEFE1C9); // cards, quotes, the stage
  static const cocoa = Color(0xFF7A4F2C); // primary actions
  static const walnut = Color(0xFF43301F); // tab bar, campus card
  static const ochre = Color(0xFFC98A33); // due dates & daily quote
  static const brick = Color(0xFF93331E); // overdue, errors, decline

  // Supporting tones.
  static const ink = Color(0xFF231A12); // body text (12:1 on paper)
  static const inkSoft = Color(0xFF6E5A47); // secondary text
  static const inkFaint = Color(0xFF9A8670);
  static const field = Color(0xFFFDFAF4); // inputs and white cards
  static const line = Color(0xFFDCC9A8); // borders
  static const lineSoft = Color(0xFFE8DAC2);
  static const disabled = Color(0xFFE0CDAE);

  // Status tags — colour always travels with a word.
  static const greenBg = Color(0xFFE2E7D2);
  static const greenFg = Color(0xFF4A5A2B);
  static const greenStrong = Color(0xFF4E6233);
  static const amberBg = Color(0xFFF6E4B8);
  static const amberFg = Color(0xFF7A5414);
  static const redBg = Color(0xFFF6DACF);
  static const redFg = Color(0xFF93331E);
  static const errorFill = Color(0xFFFCF1EE);
}

/// Lora for what is read, Inter for what is tapped.
class AppText {
  AppText._();

  static TextStyle serif({
    double size = 16,
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.ink,
    FontStyle style = FontStyle.normal,
    double? height,
  }) =>
      GoogleFonts.lora(
        fontSize: size,
        fontWeight: weight,
        color: color,
        fontStyle: style,
        height: height,
      );

  static TextStyle sans({
    double size = 15,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.ink,
    double? height,
    double? letterSpacing,
  }) =>
      GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  static TextStyle display({double size = 36, Color color = AppColors.ink}) =>
      serif(size: size, weight: FontWeight.w700, color: color, height: 1.12);

  /// Small spaced uppercase label, e.g. "STEP 1 OF 2 · YOUR DETAILS".
  static TextStyle overline({Color color = AppColors.inkSoft, double size = 12}) =>
      sans(size: size, weight: FontWeight.w700, color: color, letterSpacing: 1.6);

  static TextStyle label() =>
      sans(size: 14, weight: FontWeight.w600, color: AppColors.inkSoft);

  static TextStyle hint() => sans(size: 13, color: AppColors.inkSoft, height: 1.4);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.cocoa,
      primary: AppColors.cocoa,
      secondary: AppColors.ochre,
      error: AppColors.brick,
      surface: AppColors.paper,
    ),
    scaffoldBackgroundColor: AppColors.paper,
  );
  return base.copyWith(
    textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    splashFactory: InkSparkle.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.cocoa,
      selectionColor: AppColors.amberBg,
      selectionHandleColor: AppColors.cocoa,
    ),
  );
}
