import 'package:flutter/material.dart';

class AppColors {
  // =========================
  // Primary Brand Colors (Green Health)
  // =========================
  static const Color primary   = Color(0xFF2E7D32); // Deep Forest Green
  static const Color secondary = Color(0xFF43A047); // Medium Green
  static const Color accent    = Color(0xFF81C784); // Soft Accent Green

  // =========================
  // Background Colors
  // =========================
  static const Color backgroundLight = Color(0xFFF1F8F4); // Light Green-White
  static const Color backgroundDark  = Color(0xFF0D1B0E); // Deep Dark Green

  // =========================
  // Surface / Card Colors
  // =========================
  static const Color surfaceLight = Colors.white;
  static const Color surfaceDark  = Color(0xFF1A2E1B); // Dark Green Surface

  // =========================
  // Feature Colors
  // =========================
  static const Color sleep          = Color(0xFF00796B); // Deep Teal-Green (Sleep)
  static const Color sleepLight     = Color(0xFF4DB6AC); // Light Sleep
  static const Color hydration      = Color(0xFF26A69A); // Teal (Hydration)
  static const Color hydrationLight = Color(0xFF80CBC4); // Light Hydration
  static const Color nutrition      = Color(0xFF66BB6A); // Fresh Green (Nutrition)
  static const Color nutritionLight = Color(0xFFA5D6A7); // Light Nutrition

  // =========================
  // Text Colors
  // =========================
  static const Color textPrimary   = Color(0xFF1B3A1E); // Very Dark Green-Black
  static const Color textSecondary = Color(0xFF4A7050); // Muted Green-Gray
  static const Color textLight     = Color(0xFF8EAD91); // Light Green-Gray
  static const Color textDark      = Color(0xFFE8F5E9); // Light for dark bg

  // =========================
  // Status Colors
  // =========================
  static const Color success = Color(0xFF43A047);
  static const Color error   = Color(0xFFEF5350);
  static const Color warning = Color(0xFFF9A825);

  // =========================
  // Dark Mode Card/Surface Tones
  // =========================
  static const Color darkCard    = Color(0xFF1E3320);
  static const Color darkCardAlt = Color(0xFF243B26);

  // =========================
  // Gradients
  // =========================
  static const List<Color> primaryGradient = [
    Color(0xFF2E7D32),
    Color(0xFF43A047),
  ];

  static const List<Color> sleepGradient = [
    Color(0xFF00796B),
    Color(0xFF26A69A),
  ];

  static const List<Color> nutritionGradient = [
    Color(0xFF43A047),
    Color(0xFF66BB6A),
  ];

  static const List<Color> hydrationGradient = [
    Color(0xFF26A69A),
    Color(0xFF80CBC4),
  ];
}
