import 'package:flutter/material.dart';

class AppColors {
  // Solid Colors
  static const Color primary = Color(0xFF0573FA); // Main brand blue
  static const Color secondary = Color(0xFFFF9900); // Accent orange
  static const Color background = Color(0xFFF9F9F9); // Light gray background
  static const Color textPrimary = Colors.black87;
  static const Color textSecondary = Colors.grey;
  static const Color cardBg = Colors.green;

  static const Color white = Colors.white;
  static const Color black = Colors.black;

  static const Color textFieldBg = Color(0xFFF2F2F2);
  static const Color border = Color(0xFFDDDDDD);
  static const Color lightPrimary = Color(0xFFE7F0FF); // Very light blue
  static const Color darkPrimary = Color(0xFF0054C9); // Darker blue shade

  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE57373);

  // Gradients (using lightPrimary as base)

  /// Main brand gradient — from lightPrimary to primary (top → bottom)
  static const LinearGradient mainGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [primary, darkPrimary],
    stops: [0.0, 1.0],
  );

  /// Light to dark blue gradient (great for cards, headers)
  static const LinearGradient blueDepthGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFE7F0FF), // lightPrimary
      Color(0xFF4A9FFF), // lighter mid blue
      Color(0xFF0054C9), // darkPrimary
    ],
    stops: [0.0, 0.5, 1.0],
  );

  static const LinearGradient appBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFDFFFE6), Color(0xFF2779BA)],
    stops: [0.0, 1.0],
  );

  /// Subtle light blue gradient (perfect for background or containers)
  static const LinearGradient lightSubtleGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFF5F9FF), // Very light
      Color(0xFFE7F0FF), // lightPrimary
    ],
  );

  /// Vibrant accent gradient (combine with secondary orange)
  static const LinearGradient vibrantGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFE7F0FF), // lightPrimary
      Color(0xFFFF9900), // secondary orange
      Color(0xFFFF6B00), // deeper orange
    ],
    stops: [0.0, 0.6, 1.0],
  );

  /// Cool blue to cyan gradient (modern & fresh)
  static const LinearGradient coolGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFE7F0FF), // lightPrimary
      Color(0xFF4FC3F7), // cyan
    ],
  );

  // Helper method to use gradient easily in BoxDecoration
  static BoxDecoration get mainGradientBox => BoxDecoration(
    gradient: mainGradient,
    borderRadius: BorderRadius.circular(12),
  );
}
