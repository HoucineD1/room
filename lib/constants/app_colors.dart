// lib/constants/app_colors.dart
import 'package:flutter/material.dart';

/// Palette de couleurs de l’app Roomy
class AppColors {
  AppColors._();

  // ─── LIGHT THEME ─────────────────────────────────────────────────────────────

  /// Couleur principale (deep scarlet red)
  static const Color primary = Color(0xFF8B0000);

  /// Couleur secondaire (soft coral) pour éléments UI, surbrillance…
  static const Color secondary = Color(0xFFFF6F61);

  /// Texte ou icônes sur fond primary
  static const Color onPrimary = Colors.white;

  /// Texte ou icônes sur fond secondary
  static const Color onSecondary = Colors.white;

  /// Fond clair
  static const Color backgroundLight = Colors.white;

  /// Surface claire (cards, bottom sheets…)
  static const Color surfaceLight = Color(0xFFFDFDFD);

  /// Texte principal sur fond clair
  static const Color onBackgroundLight = Colors.black87;

  /// Texte secondaire sur surface claire
  static const Color onSurfaceLight = Colors.black87;

  // ─── DARK THEME ──────────────────────────────────────────────────────────────

  /// Fond général sombre
  static const Color backgroundDark = Color(0xFF121212);

  /// Surface sombre (cards, bottom sheets…)
  static const Color surfaceDark = Color(0xFF1E1E1E);

  /// Couleur principale en dark mode (plus foncé)
  static const Color primaryDark = Color(0xFF660000);

  /// Couleur secondaire en dark mode (bordô foncé)
  static const Color secondaryDark = Color(0xFFB22222);

  /// Texte ou icônes sur fond primaryDark
  static const Color onPrimaryDark = Colors.white;

  /// Texte ou icônes sur fond secondaryDark
  static const Color onSecondaryDark = Colors.white;

  /// Texte principal sur fond dark
  static const Color onBackgroundDark = Colors.white70;

  /// Texte secondaire sur surface dark
  static const Color onSurfaceDark = Colors.white70;
}
