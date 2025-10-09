import 'package:flutter/material.dart';

class AppTheme {
  static const List<Color> _lightGradient = [
    Color.fromARGB(255, 192, 191, 191),
    Color.fromARGB(255, 219, 221, 235),
  ];
  static const List<Color> _darkGradient = [
    Color.fromARGB(255, 65, 65, 65),
    Color.fromARGB(255, 0, 0, 0),
  ];

  static List<Color> gradient(bool isLight) =>
      isLight ? _lightGradient : _darkGradient;

  static Color onBackground(bool isLight) =>
      isLight ? Colors.black87 : Colors.white;

  static Color accentText(bool isLight) => isLight
      ? const Color(0xFF222222)
      : const Color.fromARGB(255, 237, 223, 252);

  static Color logoTint(bool isLight) => isLight
      ? const Color.fromARGB(120, 0, 0, 0)
      : const Color.fromARGB(150, 255, 255, 255);

  static bool isLightOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;
}
