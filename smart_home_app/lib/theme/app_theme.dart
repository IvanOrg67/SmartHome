import 'package:flutter/material.dart';

/// Colores de la aplicación
class AppColors {
  // Primarios
  static const Color primary = Color(0xFF2196F3);
  static const Color primaryLight = Color(0xFF64B5F6);
  static const Color primaryDark = Color(0xFF1976D2);
  
  // Fondo
  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  
  // Texto
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  
  // Estados
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFFC107);
  static const Color error = Color(0xFFEF4444);
  
  // Sensores
  static const Color temperature = Color(0xFFFF6B6B);
  static const Color humidity = Color(0xFF4ECDC4);
  static const Color rain = Color(0xFF45B7D1);
  static const Color sound = Color(0xFFFFBE0B);
  static const Color door = Color(0xFF9B59B6);
  static const Color lights = Color(0xFFFFC107);
  static const Color rfid = Color(0xFF00BCD4);
}

/// Tema de la aplicación
class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
      ),
    );
  }
}
