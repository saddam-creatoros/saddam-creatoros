import 'package:flutter/material.dart';

class CreatorOSDesign {
  static const bg = Color(0xFF0B0B10);
  static const surface = Color(0xFF15151D);
  static const surface2 = Color(0xFF1D1D27);
  static const violet = Color(0xFF8B5CF6);
  static const cyan = Color(0xFF22D3EE);
  static const text = Color(0xFFF8FAFC);
  static const muted = Color(0xFF94A3B8);
  static const border = Color(0xFF2A2A36);

  static ThemeData dark() => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    colorScheme: const ColorScheme.dark(primary: violet, secondary: cyan, surface: surface),
    useMaterial3: true,
    cardTheme: const CardThemeData(color: surface, margin: EdgeInsets.zero),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: surface2,
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: border)),
    ),
  );
}
