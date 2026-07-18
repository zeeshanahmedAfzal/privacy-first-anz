import 'package:flutter/material.dart';

class AppColors {
  // Brand Backgrounds
  static const Color darkBackground = Color(0xFF0F0E13);
  static const Color cardBg = Color(0xFF1E1B26);
  static const Color glassBg = Color(0x33FFFFFF);
  
  // Neon Accent Colors
  static const Color primaryNeon = Color(0xFF9E00FF);
  static const Color primaryNeonLight = Color(0xFFD688FF);
  static const Color secondaryCyan = Color(0xFF00FFF0);
  
  // Alert Status Colors
  static const Color alertWrongParking = Color(0xFFFF3B30);
  static const Color alertWindowOpen = Color(0xFFFF9500);
  static const Color alertLightsOn = Color(0xFF34C759);
  
  // Emergency Accent
  static const Color emergencyRed = Color(0xFFFF2D55);
  
  // Gradients
  static const LinearGradient neonPurpleCyan = LinearGradient(
    colors: [primaryNeon, secondaryCyan],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1F1D2C), Color(0xFF171520)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient emergencyGradient = LinearGradient(
    colors: [Color(0xFFFF2D55), Color(0xFFFF5E62)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Text Colors
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB0AEC3);
  static const Color textMuted = Color(0xFF6E6C7D);
}
