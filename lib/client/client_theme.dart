import 'package:flutter/material.dart';

const clientInk = Color(0xFF10253E);
const clientPaper = Color(0xFFF5F7FA);
const clientAmber = Color(0xFFFFAB40);

final clientTheme = _buildClientTheme();

ThemeData _buildClientTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: clientInk).copyWith(
    primary: clientInk,
    secondary: clientAmber,
    surface: clientPaper,
    onSurface: clientInk,
  );
  const heading = TextStyle(fontWeight: FontWeight.w700, height: 1.2);
  return ThemeData(
    fontFamily: 'Manrope',
    colorScheme: scheme,
    scaffoldBackgroundColor: clientPaper,
    appBarTheme: const AppBarTheme(
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontFamily: 'Manrope',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: clientInk,
      ),
      backgroundColor: Colors.white,
      foregroundColor: clientInk,
    ),
    textTheme: TextTheme(
      headlineMedium: heading.copyWith(fontSize: 24),
      headlineSmall: heading.copyWith(fontSize: 20),
      bodyMedium: const TextStyle(fontSize: 14, height: 1.4),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Color(0xFFFFE6C3),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFDDE4ED)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFC4D0DE)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );
}

MaterialPageRoute<T> clientRoute<T>({required WidgetBuilder builder}) =>
    MaterialPageRoute<T>(
      builder: (context) => Theme(
        data: clientTheme,
        child: Builder(builder: builder),
      ),
    );
