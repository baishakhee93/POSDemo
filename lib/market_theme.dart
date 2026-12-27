import 'package:flutter/material.dart';

const marketBackground = Color(0xFFFEF8EE);
const marketInk = Color(0xFF420037);
const marketPrimary = Color(0xFF6D0457);
const marketCheckout = Color(0xFF630260);
const marketAccent = Color(0xFF8C2C9A);
const marketAddress = Color(0xFFFAF0E8);
const marketSelected = Color(0xFFF8EEEE);
const marketOutline = Color(0xFFE4CFD3);
const marketDivider = Color(0xFFE6D9D2);
const marketCardEdge = Color(0xFFF6E9DF);
const marketStar = Color(0xFFF8A613);
const marketDelivery = Color(0xFF3B8D4C);

ThemeData marketTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: marketPrimary,
    primary: marketPrimary,
    secondary: marketAccent,
    surface: marketBackground,
    onSurface: marketInk,
    onPrimary: Colors.white,
    outline: marketOutline,
    outlineVariant: marketDivider,
  );
  final theme = ThemeData(useMaterial3: true, colorScheme: scheme);
  return theme.copyWith(
    scaffoldBackgroundColor: marketBackground,
    canvasColor: marketBackground,
    textTheme: theme.textTheme.apply(
      bodyColor: marketInk,
      displayColor: marketInk,
    ),
    appBarTheme: const AppBarTheme(
      foregroundColor: marketInk,
      backgroundColor: marketBackground,
      surfaceTintColor: Colors.transparent,
    ),
    dividerTheme: const DividerThemeData(color: marketDivider),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: marketBackground,
      indicatorColor: marketSelected,
    ),
    cardTheme: const CardThemeData(
      color: marketBackground,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: marketCardEdge),
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: marketOutline),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: marketPrimary),
      ),
    ),
  );
}
