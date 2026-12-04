import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ألوان PriceBot
class C {
  static const bg = Color(0xFFF8F9FC);
  static const card = Colors.white;
  static const line = Color(0xFFECEEF2);
  static const orange = Color(0xFFFF6B00);
  static const orangeDark = Color(0xFFE55F00);
  static const orangeSoft = Color(0xFFFFF3E8);
  static const blue = Color(0xFF3B7EF8);
  static const blueSoft = Color(0xFFEEF4FF);
  static const green = Color(0xFF10B981);
  static const greenSoft = Color(0xFFECFDF5);
  static const red = Color(0xFFEF4444);
  static const redSoft = Color(0xFFFEF2F2);
  static const star = Color(0xFFFBBF24);
  static const ink = Color(0xFF0F172A);
  static const text2 = Color(0xFF475569);
  static const muted = Color(0xFF94A3B8);
}

BoxDecoration cardBox({Color color = C.card, double r = 16}) => BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(r),
      border: Border.all(color: C.line, width: 1.5),
      boxShadow: const [
        BoxShadow(color: Color(0x0F000000), blurRadius: 3, offset: Offset(0, 1)),
        BoxShadow(color: Color(0x0D000000), blurRadius: 16, offset: Offset(0, 4)),
      ],
    );

TextStyle inter(double size, {FontWeight w = FontWeight.w800, Color color = C.ink, TextDecoration? deco}) =>
    GoogleFonts.inter(fontSize: size, fontWeight: w, color: color, decoration: deco);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.orange, primary: C.orange, surface: C.bg),
    scaffoldBackgroundColor: C.bg,
  );
  OutlineInputBorder b(Color c, [double w = 1.5]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: w));
  return base.copyWith(
    textTheme: GoogleFonts.cairoTextTheme(base.textTheme).apply(bodyColor: C.ink, displayColor: C.ink),
    appBarTheme: const AppBarTheme(backgroundColor: C.bg, elevation: 0, scrolledUnderElevation: 0, foregroundColor: C.ink),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.bg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: b(C.line),
      enabledBorder: b(C.line),
      focusedBorder: b(C.orange),
      hintStyle: const TextStyle(color: C.muted, fontSize: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.orange,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 16),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.ink,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: GoogleFonts.cairo(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
