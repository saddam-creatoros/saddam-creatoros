import 'package:flutter/material.dart';

/// CreatorOS visual language.
///
/// The UI is intentionally sophisticated and restrained: neutral creative
/// workspaces carry the brand, while accents communicate meaning and state.
/// AI is a capability inside CreatorOS, not the visual identity of the app.
class CreatorOSDesign {
  // Core workspace neutrals.
  static const bg = Color(0xFF090A0D);
  static const surface = Color(0xFF111318);
  static const surface2 = Color(0xFF171A20);
  static const surface3 = Color(0xFF1E222A);

  // Brand accents — use selectively, never as full-screen decoration.
  static const violet = Color(0xFF7657D9);
  static const violetBright = Color(0xFF9278E6);
  static const cyan = Color(0xFF3BAFC2);

  // Semantic accents.
  static const success = Color(0xFF3BAA78);
  static const warning = Color(0xFFD49A35);
  static const danger = Color(0xFFD65A5A);

  // Typography and structure.
  static const text = Color(0xFFF3F4F6);
  static const muted = Color(0xFF9AA1AD);
  static const border = Color(0xFF292E37);

  static ThemeData dark() => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    colorScheme: const ColorScheme.dark(
      primary: violet,
      secondary: cyan,
      surface: surface,
      error: danger,
    ),
    useMaterial3: true,
    cardTheme: const CardThemeData(
      color: surface,
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: surface2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: violet),
      ),
    ),
  );
}
