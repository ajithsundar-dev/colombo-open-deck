// Layer:   Core
// Purpose: Material 3 theme, brand colours and category icons.

import 'package:material_ui/material_ui.dart';

/// Material 3 theme built around the red of Colombo's double-decker buses.
class AppTheme {
  AppTheme._();

  static const busRed = Color(0xFFC62828);
  static const oceanBlue = Color(0xFF1565C0);
  static const sunsetOrange = Color(0xFFEF6C00);
  static const success = Color(0xFF2E7D32);
  static const warning = Color(0xFFF9A825);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: busRed, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      chipTheme: ChipThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }

  static Color hex(String? value, {Color fallback = busRed}) {
    if (value == null || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) return fallback;
    return Color(int.parse('FF${value.substring(1)}', radix: 16));
  }

  static IconData categoryIcon(String category) => switch (category) {
        'temple' => Icons.temple_buddhist,
        'park' => Icons.park,
        'museum' => Icons.museum,
        'market' => Icons.storefront,
        'beach' => Icons.beach_access,
        'shopping' => Icons.shopping_bag,
        'heritage' => Icons.account_balance,
        _ => Icons.place,
      };
}
