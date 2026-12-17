import 'package:flutter/material.dart';

/// Colors and text styles shared by every screen.
class AppTheme {
  AppTheme._();

  static const Color seed = Color(0xFFE21C48);

  static ThemeData get data {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Colors.black,
    );
  }
}
