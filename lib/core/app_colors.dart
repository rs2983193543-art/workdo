import 'package:flutter/material.dart';

class AppColors {
  // Master "Warm Minimalist" Palette (Strict Specification)
  static const Color warmAlabaster = Color(0xFFFAF7F2); // Primary App Background
  static const Color softSand = Color(0xFFF2ECE1);       // Surface / Cards
  static const Color pureWarmWhite = Color(0xFFFFFFFF);   // Elevated Surface / Modals
  static const Color borderWarm = Color(0xFFE6DFD3);      // Card & Modal borders

  // Primary Brand Accent
  static const Color burntTerracotta = Color(0xFFD96B43); // Primary CTAs & Buttons
  static const Color burntTerracottaHover = Color(0xFFC25932);

  // Secondary Accent
  static const Color warmOchre = Color(0xFFE5A93C);       // Ratings, Badges, Partner Highlights

  // 3-Mode Category Accents
  // Mode 1: Instant (Rapido/InDrive Style)
  static const Color mode1InstantBg = Color(0xFFFCEEE8);
  static const Color mode1InstantText = Color(0xFFD96B43);

  // Mode 2: Daily (Trial + Monthly Subscription)
  static const Color mode2DailyBg = Color(0xFFEBF1EC);
  static const Color mode2DailyText = Color(0xFF4A6B53); // Sage Green

  // Mode 3: Pro Projects (High-Ticket Portfolio & Bidding)
  static const Color mode3ProBg = Color(0xFFEFECE6);
  static const Color mode3ProText = Color(0xFF5C4D42);   // Rich Umber
  static const Color mode3ProAccent = Color(0xFF7A583E); // Rich Amber / Umber Accent

  // Typography
  static const Color deepEspresso = Color(0xFF231F1E);    // Primary text
  static const Color mutedTaupe = Color(0xFF787067);      // Secondary text / subtitles

  // Status Colors
  static const Color statusOnlineSuccess = Color(0xFF3F7D58); // Online / Success
  static const Color statusWarningCounter = Color(0xFFD98A2B); // Warning / Counter-Bid
  static const Color statusErrorCancel = Color(0xFFC84B31);    // Error / Cancel

  // Dark Theme Accents (Warm Charcoal)
  static const Color darkScaffold = Color(0xFF1B1816);
  static const Color darkCard = Color(0xFF25221F);
  static const Color darkBorder = Color(0xFF38332E);
  static const Color darkTextPrimary = Color(0xFFF7F4EE);
  static const Color darkTextSecondary = Color(0xFFAAA39B);

  // Backward compatibility aliases
  static const Color warmCream = warmAlabaster;
  static const Color darkCharcoal = deepEspresso;
  static const Color warmTerracotta = burntTerracotta;
  static const Color lightTerracotta = mode1InstantBg;
  static const Color cardBorderLight = borderWarm;
  static const Color textMuted = mutedTaupe;
  static const Color textMutedLight = mutedTaupe;
  static const Color success = statusOnlineSuccess;
  static const Color successLight = mode2DailyBg;
  static const Color warning = statusWarningCounter;
  static const Color warningLight = Color(0xFFFFF7ED);
  static const Color info = Color(0xFF2B6CB0);
  static const Color infoLight = Color(0xFFEBF8FF);
  static const Color error = statusErrorCancel;
}
