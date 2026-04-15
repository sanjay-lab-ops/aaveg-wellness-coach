import 'package:flutter/material.dart';

class AppColors {
  // Primary - deep emerald green
  static const Color primary = Color(0xFF00875A);
  static const Color primaryDark = Color(0xFF005C3B);
  static const Color primaryLight = Color(0xFF34C78A);

  // Gold / luxury accent
  static const Color gold = Color(0xFFE8B84B);
  static const Color goldDark = Color(0xFFB8891A);
  static const Color goldLight = Color(0xFFFFF8E1);

  // Energy accent
  static const Color accent = Color(0xFFFF6B35);
  static const Color accentLight = Color(0xFFFFEDE6);

  // Backgrounds
  static const Color background = Color(0xFFF4F6F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFEEF5F0);

  // Dark luxury (for hero sections)
  static const Color darkBg = Color(0xFF0B1D13);
  static const Color darkCard = Color(0xFF152A1E);
  static const Color darkSurface = Color(0xFF1E3A28);

  // Text
  static const Color textPrimary = Color(0xFF0D1F16);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);

  // Status
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Borders
  static const Color cardBorder = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFF3F4F6);

  // Weight
  static const Color weightLoss = Color(0xFF10B981);
  static const Color weightGain = Color(0xFFEF4444);
  static const Color weightStable = Color(0xFF3B82F6);

  // Attendance
  static const Color present = Color(0xFF00875A);
  static const Color absent = Color(0xFFEF4444);
  static const Color late = Color(0xFFF59E0B);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00875A), Color(0xFF005C3B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient luxuryGradient = LinearGradient(
    colors: [Color(0xFF0B1D13), Color(0xFF1A3D25), Color(0xFF0B1D13)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFE8B84B), Color(0xFFB8891A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF0B1D13), Color(0xFF1A3D25)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF00875A), Color(0xFF34C78A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
