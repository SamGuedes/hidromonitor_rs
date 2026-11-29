import 'package:flutter/material.dart';

class AppTheme {
  // Paleta oficial inspirada na Defesa Civil RS
  static const Color azulMarinho = Color(0xFF040235);
  static const Color laranja = Color(0xFFF26B2C);
  static const Color laranjaClaro = Color(0xFFFF8A45);

  // Status
  static const Color corNormal = Color(0xFF26A65B);
  static const Color corAtencao = Color(0xFFFFB300);
  static const Color corAlerta = Color(0xFFE65100);
  static const Color corEmergencia = Color(0xFFC62828);
  static const Color corManutencao = Color(0xFF78909C);

  // Backgrounds
  static const Color bgPrimary = Color(0xFFF5F7FB);
  static const Color bgSecundary = Color(0xFFFFFFFF);
  static const Color bgCard = Color(0xFFFFFFFF);

  static ThemeData get tema {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: azulMarinho,
        primary: azulMarinho,
        secondary: laranja,
        surface: bgSecundary,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: bgPrimary,
      appBarTheme: const AppBarTheme(
        backgroundColor: azulMarinho,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: bgCard,
        elevation: 2,
        shadowColor: Colors.black12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: azulMarinho,
        indicatorColor: laranja.withOpacity(0.25),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11, color: Colors.white70),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: Colors.white, size: 24);
          }
          return IconThemeData(color: Colors.white.withOpacity(0.6), size: 22);
        }),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: laranja,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDBE3EF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDBE3EF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: azulMarinho, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        hintStyle: const TextStyle(color: Color(0xFF9BA8BB)),
      ),
    );
  }
}
