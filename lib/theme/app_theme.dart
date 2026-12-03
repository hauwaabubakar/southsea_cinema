import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';

class AppTheme {
  const AppTheme._();

  static final ThemeData dark = ThemeData.dark().copyWith(
    scaffoldBackgroundColor: cinemaBackground,
    colorScheme: ColorScheme.fromSeed(
      seedColor: cinemaBrand,
      brightness: Brightness.dark,
      primary: cinemaBrand,
      surface: cinemaSurface,
    ).copyWith(
      onPrimary: cinemaFontWhite,
      onSurface: cinemaFontWhite,
      onSurfaceVariant: cinemaFontMuted,
      secondary: cinemaBrand,
      tertiary: cinemaBrandLight,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: cinemaSurface,
      iconTheme: IconThemeData(color: cinemaBrand),
      titleTextStyle: cinemaHeaderStyle,
      elevation: 0,
    ),
  );

  static final ThemeData light = ThemeData.light().copyWith(
    scaffoldBackgroundColor: const Color(0xFFF5F6F8),
    colorScheme: ColorScheme.fromSeed(
      seedColor: cinemaBrand,
      brightness: Brightness.light,
      primary: cinemaBrandDark,
      surface: Colors.white,
    ).copyWith(
      onPrimary: const Color(0xFF1B1E28),
      onSurface: const Color(0xFF1B1E28),
      onSurfaceVariant: const Color(0xFF555B69),
      secondary: const Color(0xFF176B81),
      tertiary: const Color(0xFF176B81),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      iconTheme: IconThemeData(color: const Color(0xFF176B81)),
      titleTextStyle: TextStyle(
        color: Color(0xFF1B1E28),
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
      elevation: 0,
    ),
  );
}
