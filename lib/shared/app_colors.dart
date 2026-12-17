import 'package:flutter/material.dart';

// Colors from the PathFinder Figma design.
class AppColors {
  static const Color primary = Color(0xFF5B3DF5);
  static const Color primaryLight = Color(0xFFEDE9FE);
  static const Color background = Color(0xFFF7F7FB);
  static const Color border = Color(0xFFE5E7EB);
  static const Color text = Color(0xFF111827);
  static const Color grey = Color(0xFF6B7280);
  static const Color green = Color(0xFF16A34A);
  static const Color greenLight = Color(0xFFDCFCE7);
  static const Color orange = Color(0xFFF59E0B);
  static const Color orangeLight = Color(0xFFFFF4E0);
  static const Color red = Color(0xFFDC2626);

  static const Color greenDark = Color(0xFF059669);
  static const Color redLight = Color(0xFFFDECEC);
  static const Color code = Color(0xFF16161F); // code box background

  // Dark mode
  static const Color darkBackground = Color(0xFF121218);
  static const Color darkCard = Color(0xFF1E1E28);

  // The color of a card or a text field (white, or dark in dark mode).
  static Color card(BuildContext context) => Theme.of(context).cardTheme.color!;

  // The thin border around cards.
  static Color line(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
          ? border
          : const Color(0xFF34344A);

  // Light pastel colors (primaryLight, greenLight, orangeLight)
  // become dark in dark mode so the white text stays readable.
  static Color soft(BuildContext context, Color lightColor) {
    if (Theme.of(context).brightness == Brightness.light) return lightColor;
    return Color.lerp(lightColor, darkCard, 0.85)!;
  }
}
