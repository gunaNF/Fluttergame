import 'package:flutter/material.dart';
import 'routes/app_routing.dart';

class AppTheme {
  static const Color bgCanvas = Color(0xFF0F1115);
  static const Color bgCard = Color(0xFF171A21);
  static const Color bgInput = Color(0xFF1E232D);
  static const Color borderSubtle = Color(0xFF272D3A);
  static const Color accentGold = Color(0xFFE5A93C);
  static const Color textPrimary = Color(0xFFF3F4F6);
  static const Color textSecondary = Color(0xFF9CA3AF);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgCanvas,
      cardColor: bgCard,
      colorScheme: const ColorScheme.dark(
        primary: accentGold,
        secondary: Color(0xFF60A5FA),
        surface: bgCard,
        onPrimary: Color(0xFF111317),
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF12151B),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: borderSubtle,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgInput,
        hintStyle: const TextStyle(color: textSecondary, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: accentGold, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
      ),
      useMaterial3: true,
    );
  }
}

void main() {
  runApp(const PcGameBlokApp());
}

class PcGameBlokApp extends StatelessWidget {
  const PcGameBlokApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PcGameBlok',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      initialRoute: AppRouting.splash,
      onGenerateRoute: AppRouting.generateRoute,
    );
  }
}