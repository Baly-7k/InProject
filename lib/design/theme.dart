import 'package:material_ui/material_ui.dart';

import 'brand.dart';

abstract final class InProjectTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: InProjectColors.navy)
        .copyWith(
          primary: InProjectColors.navy,
          secondary: InProjectColors.orange,
          onSecondary: InProjectColors.navy,
          surface: Colors.white,
          error: InProjectColors.error,
          outline: InProjectColors.border,
        );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: InProjectColors.background,
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: InProjectColors.navy,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: InProjectColors.navy,
        ),
        titleMedium: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: InProjectColors.navy,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.5,
          color: InProjectColors.navy,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.5,
          color: InProjectColors.navy,
        ),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: InProjectColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: InProjectColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: InProjectColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: InProjectColors.navy, width: 2),
        ),
        labelStyle: const TextStyle(color: InProjectColors.muted),
        floatingLabelStyle: const TextStyle(color: InProjectColors.navy),
        helperMaxLines: 3,
        errorMaxLines: 3,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: InProjectColors.navy,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: shape,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: InProjectColors.navy,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: InProjectColors.navy,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: InProjectColors.border),
          shape: shape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: InProjectColors.navy,
          minimumSize: const Size(48, 48),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: InProjectColors.navy,
        unselectedItemColor: InProjectColors.muted,
        elevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: InProjectColors.navy,
        actionTextColor: InProjectColors.orange,
        behavior: SnackBarBehavior.floating,
        shape: shape,
      ),
      dividerTheme: const DividerThemeData(color: InProjectColors.border),
    );
  }
}
