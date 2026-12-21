import 'package:material_ui/material_ui.dart';

class SazColors {
  static const red = Color(0xFF5A1216);
  static const deep = Color(0xFF1D0507);
  static const ember = Color(0xFF8A2A1C);
  static const gold = Color(0xFFFFC83D);
  static const turquoise = Color(0xFF3CC6B4);
  static const cream = Color(0xFFF7EAD3);
  static const mute = Color(0xFFD8BFA4);
  static const panel = Color(0xFF2A0B0C);
  static const border = Color(0xFF6B3B2C);
}

/// Başlıklar için tırnaklı yazı; cihazda olan ilk aile kullanılır.
const String serifFamily = 'Georgia';
const List<String> serifFallback = ['Noto Serif', 'serif', 'Times New Roman'];

ThemeData sazTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: SazColors.red,
    brightness: Brightness.dark,
    primary: SazColors.gold,
    onPrimary: const Color(0xFF2A0A05),
    secondary: SazColors.turquoise,
    surface: const Color(0xFF1A0607),
    onSurface: SazColors.cream,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFF120405),
    appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF120405), foregroundColor: SazColors.cream),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SazColors.panel,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: SazColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: SazColors.border),
      ),
      labelStyle: const TextStyle(color: SazColors.mute),
    ),
  );
}
