import 'package:flutter/material.dart';

/// Merchant portal color scheme - professional teal/cyan theme
class MerchantColors {
  // Primary colors
  static const Color primaryTeal = Color(0xFF0D9488);
  static const Color primaryDark = Color(0xFF0F766E);
  static const Color primaryLight = Color(0xFF14B8A6);
  
  // Accent colors
  static const Color accentOrange = Color(0xFFFF6B35);
  static const Color accentPurple = Color(0xFF8B5CF6);
  
  // Dark theme surfaces
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkCard = Color(0xFF334155);
  
  // Light theme surfaces
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  
  // Text colors
  static const Color lightTextPrimary = Color(0xFF1E293B);
  static const Color lightTextSecondary = Color(0xFF64748B);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  
  // Status colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);
}

/// Merchant portal theme builder
class MerchantTheme {
  static ThemeData build({bool dark = true}) {
    final colorScheme = dark
        ? ColorScheme.dark(
            primary: MerchantColors.primaryTeal,
            secondary: MerchantColors.accentOrange,
            surface: MerchantColors.darkSurface,
            error: MerchantColors.error,
          )
        : ColorScheme.light(
            primary: MerchantColors.primaryTeal,
            secondary: MerchantColors.accentOrange,
            surface: MerchantColors.lightSurface,
            error: MerchantColors.error,
          );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: dark ? MerchantColors.darkBackground : MerchantColors.lightBackground,
      
      // App bar theme
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? MerchantColors.darkSurface : MerchantColors.lightSurface,
        foregroundColor: dark ? MerchantColors.darkTextPrimary : MerchantColors.lightTextPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      
      // Card theme
      cardTheme: CardThemeData(
        color: dark ? MerchantColors.darkCard : MerchantColors.lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      
      // Input decoration
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark
            ? Colors.white.withValues(alpha: 0.05)
            : MerchantColors.lightBorder.withValues(alpha: 0.3),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: MerchantColors.primaryTeal, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      
      // Elevated button theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MerchantColors.primaryTeal,
          foregroundColor: Colors.white,
          minimumSize: const Size(110, 44),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      
      // Outlined button theme
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: dark ? Colors.white70 : MerchantColors.lightTextPrimary,
          side: BorderSide(color: dark ? Colors.white30 : Colors.grey.shade400),
          minimumSize: const Size(110, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      // Filled button theme
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: MerchantColors.primaryTeal,
          foregroundColor: Colors.white,
          minimumSize: const Size(110, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      
      // Text button theme
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: MerchantColors.primaryTeal,
          minimumSize: const Size(110, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      
      // Divider theme
      dividerTheme: DividerThemeData(
        color: dark ? Colors.white.withValues(alpha: 0.1) : MerchantColors.lightBorder,
      ),
      
      // Navigation rail theme
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: dark ? MerchantColors.darkSurface : MerchantColors.lightSurface,
        selectedIconTheme: const IconThemeData(color: MerchantColors.primaryTeal),
        unselectedIconTheme: IconThemeData(
          color: dark ? MerchantColors.darkTextSecondary : MerchantColors.lightTextSecondary,
        ),
        selectedLabelTextStyle: const TextStyle(
          color: MerchantColors.primaryTeal,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: dark ? MerchantColors.darkTextSecondary : MerchantColors.lightTextSecondary,
        ),
      ),
    );
  }
  
  /// Primary gradient for headers
  static LinearGradient get primaryGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [MerchantColors.primaryDark, MerchantColors.primaryTeal],
  );
}

/// Standardized button styles for uniform button layout across all dialogs and screens
class MerchantButtonStyle {
  static ButtonStyle primary({
    Color? backgroundColor,
    Color? foregroundColor,
    Size minimumSize = const Size(120, 44),
    double borderRadius = 10,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
  }) {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor ?? MerchantColors.primaryTeal,
      foregroundColor: foregroundColor ?? Colors.white,
      minimumSize: minimumSize,
      padding: padding,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }

  static ButtonStyle secondary({
    Color? borderColor,
    Color? foregroundColor,
    Size minimumSize = const Size(120, 44),
    double borderRadius = 10,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
  }) {
    return OutlinedButton.styleFrom(
      foregroundColor: foregroundColor ?? MerchantColors.primaryTeal,
      side: BorderSide(color: borderColor ?? MerchantColors.primaryTeal),
      minimumSize: minimumSize,
      padding: padding,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }

  static ButtonStyle danger({
    Size minimumSize = const Size(120, 44),
    double borderRadius = 10,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
  }) {
    return ElevatedButton.styleFrom(
      backgroundColor: MerchantColors.error,
      foregroundColor: Colors.white,
      minimumSize: minimumSize,
      padding: padding,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

