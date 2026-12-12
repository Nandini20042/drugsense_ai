import 'package:flutter/material.dart';

class AppTheme {
  // Theme Color System (Mint & Light Teal medical UI theme)
  static const Color primaryColor = Color(0xFF339989); // Mint Teal
  static const Color accentColor = Color(0xFF2E7D6F);  // Darker Teal Accent
  static const Color softMintColor = Color(0xFFE6F4F1); // Soft Light Mint
  static const Color backgroundColor = Color(0xFFEDF3F1); // Clean light grey-green background
  static const Color secondaryBackground = Color(0xFFFFFFFF); // Clean white card surfaces
  
  static const Color textDarkColor = Color(0xFF1A433D); // Deep green-teal text
  static const Color textMediumColor = Color(0xFF557B75); // Mid-tone grey-teal text
  static const Color textLightColor = Color(0xFF8BAAA5); // Light grey-teal text

  static ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: backgroundColor,
    primaryColor: primaryColor,
    cardColor: secondaryBackground,

    colorScheme: const ColorScheme.light(
      primary: primaryColor,
      secondary: accentColor,
      surface: secondaryBackground,
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: textDarkColor),
      titleTextStyle: TextStyle(
        color: textDarkColor, 
        fontSize: 16, 
        fontWeight: FontWeight.bold, 
        letterSpacing: 1.2
      ),
    ),

    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: textDarkColor),
      bodyMedium: TextStyle(color: textMediumColor),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      labelStyle: const TextStyle(color: textMediumColor, fontSize: 13),
      hintStyle: const TextStyle(color: textLightColor, fontSize: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black12, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
    ),
  );
}
