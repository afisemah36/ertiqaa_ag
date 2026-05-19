import 'package:flutter/material.dart';

/// Application Theme Configuration
/// Color Palette based on Irtiqaa Logo:
/// - White: #FEFEFE
/// - Dark Blue (Primary): #056299
/// - Beige-Gold (Accent): #8E9F94
/// - Dark Teal (Secondary): #145253
class AppTheme {
  AppTheme._();

  // ===== BRAND COLORS =====
  // Primary: Dark Blue - Main brand color
  static const Color primaryColor = Color(0xFF056299);
  static const Color primaryDark = Color(0xFF044A73);
  static const Color primaryLight = Color(0xFF3A8ABF);
  
  // Secondary: Dark Teal/Green-Blue
  static const Color secondaryColor = Color(0xFF145253);
  static const Color secondaryLight = Color(0xFF1A6B6C);
  
  // Accent: Beige-Gold (Khaki Light)
  static const Color accentColor = Color(0xFF8E9F94);
  static const Color accentLight = Color(0xFFA8B5AD);
  
  // ===== SURFACE COLORS =====
  static const Color backgroundColor = Color(0xFFFEFEFE);
  static const Color surfaceColor = Color(0xFFFEFEFE);
  static const Color cardColor = Color(0xFFFEFEFE);
  
  // ===== TEXT COLORS =====
  static const Color textPrimary = Color(0xFF145253);
  static const Color textSecondary = Color(0xFF4A5E5F);
  static const Color textLight = Color(0xFF8E9F94);
  
  // ===== STATUS COLORS =====
  static const Color success = Color(0xFF145253);
  static const Color warning = Color(0xFFD4A855);
  static const Color error = Color(0xFFB84A4A);
  static const Color info = Color(0xFF056299);

  // ===== DARK THEME COLORS =====
  static const Color darkBackground = Color(0xFF0A1F2A);
  static const Color darkSurface = Color(0xFF0D2A38);
  static const Color darkCard = Color(0xFF145253);

  // ===== INPUT & BORDER COLORS =====
  static const Color inputFillColor = Color(0xFFF5F6F5);
  static const Color borderColor = Color(0xFFD8DDD9);
  static const Color dividerColor = Color(0xFFE0E5E1);

  // ===== SEMANTIC MEDIA COLORS (derived from palette) =====
  static const Color pdfColor = Color(0xFF056299);      // Primary blue for PDF
  static const Color audioColor = Color(0xFF145253);    // Secondary teal for audio
  static const Color videoColor = Color(0xFF056299);    // Primary blue for video
  static const Color exerciseColor = Color(0xFF8E9F94); // Accent for exercises

  // ===== STATUS BACKGROUND COLORS =====
  static const Color successBg = Color(0xFFE8EFED);     // Light tint of secondary
  static const Color warningBg = Color(0xFFF5F0E8);     // Warm light variant
  static const Color errorBg = Color(0xFFFCECEC);       // Light red tint
  static const Color infoBg = Color(0xFFE8F2F8);        // Light tint of primary

  // ===== PREMIUM GRADIENTS =====
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryColor, secondaryColor],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [secondaryColor, primaryColor],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient accentGradient = LinearGradient(
    colors: [accentColor, accentLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ===== MEDIA TYPE GRADIENTS =====
  // Video: Deep blue with teal accent
  static const LinearGradient videoGradient = LinearGradient(
    colors: [Color(0xFF0A4D78), Color(0xFF145253)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // PDF: Rich blue with elegant depth
  static const LinearGradient pdfGradient = LinearGradient(
    colors: [Color(0xFF056299), Color(0xFF033D5E)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Audio: Teal with warm undertones
  static const LinearGradient audioGradient = LinearGradient(
    colors: [Color(0xFF1A6B6C), Color(0xFF0D3838)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Exercise: Warm sage with golden touch
  static const LinearGradient exerciseGradient = LinearGradient(
    colors: [Color(0xFF8E9F94), Color(0xFF6B7D70)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ===== PREMIUM OVERLAY GRADIENTS =====
  static const LinearGradient shimmerGradient = LinearGradient(
    colors: [Color(0x00FFFFFF), Color(0x33FFFFFF), Color(0x00FFFFFF)],
    stops: [0.0, 0.5, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkOverlayGradient = LinearGradient(
    colors: [Color(0x00000000), Color(0x99000000)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ===== GLASSMORPHISM COLORS =====
  static const Color glassWhite = Color(0x1AFEFEFE);
  static const Color glassBorder = Color(0x33FFFFFF);
  static const Color shadowDark = Color(0x29000000);

  // Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: secondaryColor,
        surface: surfaceColor,
        error: error,
      ),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: const BorderSide(color: primaryColor, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFillColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error),
        ),
        hintStyle: const TextStyle(color: textLight),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surfaceColor,
        selectedItemColor: primaryColor,
        unselectedItemColor: textLight,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        displayMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        headlineLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        headlineMedium: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: textSecondary,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: primaryColor,
        ),
      ),
    );
  }

  // Dark Theme
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: secondaryColor,
        surface: darkSurface,
        error: error,
      ),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: darkSurface,
        selectedItemColor: primaryColor,
        unselectedItemColor: textLight,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
