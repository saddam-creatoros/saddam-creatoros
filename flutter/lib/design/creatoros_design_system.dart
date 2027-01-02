import 'package:flutter/material.dart';

class CreatorOSDesign {
  static const bg = Color(0xFF090A0F);
  static const surface = Color(0xFF11131A);
  static const surface2 = Color(0xFF171A22);\n  static const surface3 = Color(0xFF1D202A);
  static const violet = Color(0xFF8B5CF6);
  static const cyan = Color(0xFF22D3EE);
  static const text = Color(0xFFF7F7FA);
  static const muted = Color(0xFF9AA3B2);
  static const border = Color(0xFF262B36);\n  static const violetBright = Color(0xFFA78BFA);\n  static const success = Color(0xFF34D399);\n  static const warning = Color(0xFFFBBF24);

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
