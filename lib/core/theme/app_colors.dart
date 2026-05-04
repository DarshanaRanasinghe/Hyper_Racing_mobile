import 'package:flutter/material.dart';

class AppColors {
  // Primary brand colors
  static const Color primary = Color(0xFFE53935); // Racing red
  static const Color primaryDark = Color(0xFFB71C1C); // Deep red
  static const Color accent = Color(0xFFFFD600); // Gold/yellow

  // Background layers
  static const Color bgDark = Color(0xFF0A0A0F); // Near black
  static const Color bgCard = Color(0xFF12121A); // Card background
  static const Color bgSurface = Color(0xFF1A1A26); // Surface / input bg
  static const Color bgElevated = Color(0xFF222233); // Elevated elements

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB0B0C8);
  static const Color textMuted = Color(0xFF6B6B85);

  // Status colors
  static const Color success = Color(0xFF00E676);
  static const Color warning = Color(0xFFFFD600);
  static const Color error = Color(0xFFFF1744);
  static const Color info = Color(0xFF29B6F6);

  // Coin color
  static const Color coin = Color(0xFFFFD600);

  // Gradient — used on buttons, cards, headers
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFE53935), Color(0xFF880E4F)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF12121A), Color(0xFF0A0A0F)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
