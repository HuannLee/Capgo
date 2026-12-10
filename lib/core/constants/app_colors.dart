import 'package:flutter/material.dart';

/// Design tokens trích xuất trực tiếp từ Figma CapGo
/// ("Backup Main 4 - UpgradedPrototype", mood Paper & Coffee).
abstract final class AppColors {
  // Light mode — Paper & Coffee
  static const Color bgMain = Color(0xFFFFFDFA);
  static const Color bgWhite = Color(0xFFFFFFFF);
  static const Color bgWarm = Color(0xFFF4E8DB);
  static const Color bgSoft = Color(0xFFF3ECE1);
  static const Color bgMuted = Color(0xFFE9DFD3);

  static const Color textPrimary = Color(0xFF302A24);
  static const Color textSecondary = Color(0xFF7F756A);
  static const Color textHint = Color(0xFF9F9488);

  static const Color primary = Color(0xFFA77751);
  static const Color primaryPressed = Color(0xFF966B49);
  static const Color border = Color(0xFFE9DFD3);

  static const Color success = Color(0xFF7D8E68);
  static const Color successSurface = Color(0xFFE6ECDE);
  static const Color danger = Color(0xFFB67E68);
  static const Color warmSand = Color(0xFFC2A184);
  static const Color sage = Color(0xFFAFB79D);
  static const Color creamHighlight = Color(0xFFECD8C0);

  // Dark mode — Espresso Night
  static const Color darkBgMain = Color(0xFF1C1814);
  static const Color darkSurface = Color(0xFF26211C);
  static const Color darkSurfaceElevated = Color(0xFF322B24);
  static const Color darkTextPrimary = Color(0xFFF5EFE7);
  static const Color darkTextSecondary = Color(0xFFB8ACA0);
  static const Color darkBorder = Color(0xFF3F362E);
  static const Color darkPrimary = Color(0xFFC59168);
}
