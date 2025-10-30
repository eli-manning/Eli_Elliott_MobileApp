// -----------------------------------------------------------------------
// Filename: theme.dart
// Original Author: Dan Grissom
// Creation Date: 5/21/2024
// Copyright: (c) 2024 CSC322
// Description: This file contains the themes for the app.

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////

// Flutter external package imports
import 'package:flutter/material.dart';
import 'package:csc322_starter_app/theme/colors.dart';

//////////////////////////////////////////////////////////////////////////
// LIGHT-MODE THEME
//////////////////////////////////////////////////////////////////////////
final ThemeData lightTheme = ThemeData(
  colorScheme: const ColorScheme(
    primary: CustomColors.statusInfo,
    onPrimary: Colors.black,
    secondary: CustomColors.statusInfo,
    onSecondary: Colors.black,
    surface: CustomColors.offWhite,
    error: CustomColors.statusError,
    onError: Colors.white,
    onSurface: Colors.white,
    brightness: Brightness.dark,
  ),
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: CustomColors.primaryBackgroundLightMode,
  cardColor: CustomColors.offWhite,

  // Input decoration theme - Used for TextFormFields
  inputDecorationTheme: milLightInputDecorationTheme,
  textButtonTheme: milLightTextButtonTheme,
  textTheme: Typography.whiteRedmond.apply(
    bodyColor: Colors.white,
    displayColor: Colors.white,
  ),
  bottomNavigationBarTheme: milLightBottomNavigationBarTheme,
  appBarTheme: const AppBarTheme(
    backgroundColor: CustomColors.primaryNavBarLightMode,
    foregroundColor: Colors.white,
    iconTheme: IconThemeData(color: CustomColors.statusInfo),
  ),
  iconTheme: const IconThemeData(color: CustomColors.statusInfo),
  floatingActionButtonTheme: milFloatingActionButtonTheme,
);

//////////////////////////////////////////////////////////////////////////
// DARK-MODE THEME
//////////////////////////////////////////////////////////////////////////
final ThemeData darkTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: CustomColors.statusInfo,
    brightness: Brightness.dark,
  ),
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: CustomColors.primaryBackgroundDarkMode,

  inputDecorationTheme: milLightInputDecorationTheme.copyWith(
    fillColor: CustomColors.primaryNavBarDarkMode,
    border: const UnderlineInputBorder(
      borderSide: BorderSide(color: CustomColors.statusInfoDarkMode),
      borderRadius: BorderRadius.vertical(top: Radius.circular(8.0)),
    ),
    enabledBorder: const UnderlineInputBorder(
      borderSide: BorderSide(color: CustomColors.statusInfoDarkMode),
      borderRadius: BorderRadius.vertical(top: Radius.circular(8.0)),
    ),
    focusedBorder: const UnderlineInputBorder(
      borderSide: BorderSide(color: CustomColors.statusInfoDarkMode),
      borderRadius: BorderRadius.vertical(top: Radius.circular(8.0)),
    ),
    floatingLabelStyle: const TextStyle(color: CustomColors.statusInfoDarkMode),
    labelStyle: const TextStyle(color: Colors.white),
    iconColor: CustomColors.statusInfoDarkMode,
  ),
  elevatedButtonTheme: milLightElevatedButtonTheme,
  textButtonTheme: milDarkTextButtonTheme,
  textTheme: Typography.whiteRedmond.apply(
    bodyColor: Colors.white,
    displayColor: Colors.white,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: CustomColors.primaryNavBarDarkMode,
    foregroundColor: Colors.white,
    iconTheme: IconThemeData(color: CustomColors.statusInfoDarkMode),
  ),
  bottomNavigationBarTheme: milLightBottomNavigationBarTheme.copyWith(
    backgroundColor: CustomColors.primaryNavBarDarkMode,
    selectedItemColor: CustomColors.statusInfoDarkMode,
    unselectedItemColor: Colors.white60,
  ),
  floatingActionButtonTheme: milFloatingActionButtonTheme.copyWith(
    backgroundColor: CustomColors.statusInfoDarkMode,
    foregroundColor: Colors.black,
  ),
);

// textTheme: TextTheme(
//   bodyLarge: TextStyle(color: Colors.white),
//   bodyMedium: TextStyle(color: Colors.white),
//   headlineLarge: TextStyle(color: Colors.white),
//   headlineMedium: TextStyle(color: Colors.white),
//   titleLarge: TextStyle(color: Colors.white),
//   titleMedium: TextStyle(color: Colors.white),
//   labelLarge: TextStyle(color: Colors.white),
//   labelMedium: TextStyle(color: Colors.white),
//   displayLarge: TextStyle(color: Colors.white),
//   displayMedium: TextStyle(color: Colors.white),
//   displaySmall: TextStyle(color: Colors.white),
//   titleSmall: TextStyle(color: Colors.white),
//   bodySmall: TextStyle(color: Colors.white),
// ),

//////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////
// COMMON STYLING
//////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////

//////////////////////////////////////////////////////////////////////////
// FLOATING ACTION BUTTON THEME
//////////////////////////////////////////////////////////////////////////
FloatingActionButtonThemeData milFloatingActionButtonTheme = const FloatingActionButtonThemeData(
  backgroundColor: CustomColors.statusInfo,
  foregroundColor: Colors.black,
);

//////////////////////////////////////////////////////////////////////////
// INPUT DECORATION THEME
//////////////////////////////////////////////////////////////////////////
InputDecorationTheme milLightInputDecorationTheme = InputDecorationTheme(
  filled: true,
  fillColor: CustomColors.primaryNavBarLightMode,
  border: const UnderlineInputBorder(
    borderSide: BorderSide(
      color: CustomColors.statusInfo,
    ),
    borderRadius: BorderRadius.vertical(top: Radius.circular(8.0)),
  ),
  enabledBorder: const UnderlineInputBorder(
    borderSide: BorderSide(
      color: CustomColors.statusInfo,
    ),
    borderRadius: BorderRadius.vertical(top: Radius.circular(8.0)),
  ),
  focusedBorder: const UnderlineInputBorder(
    borderSide: BorderSide(
      color: CustomColors.statusInfo,
    ),
    borderRadius: BorderRadius.vertical(top: Radius.circular(8.0)),
  ),
  floatingLabelStyle: const TextStyle(color: CustomColors.statusInfo),
  constraints: const BoxConstraints(minHeight: 70),
  labelStyle: const TextStyle(color: Colors.white),
  iconColor: CustomColors.statusInfo,
);

//////////////////////////////////////////////////////////////////////////
// ELEVATED BUTTON THEME
//////////////////////////////////////////////////////////////////////////
ElevatedButtonThemeData milLightElevatedButtonTheme = ElevatedButtonThemeData(
  style: ButtonStyle(
    // padding: MaterialStateProperty.all<EdgeInsetsGeometry>(const EdgeInsets.all(0)),
    textStyle: MaterialStateProperty.all<TextStyle>(
      const TextStyle(fontSize: 20.0, fontWeight: FontWeight.bold),
    ),
    backgroundColor: MaterialStateProperty.all<Color>(CustomColors.statusInfo),
    foregroundColor: MaterialStateProperty.all<Color>(Colors.black),
    shape: MaterialStateProperty.all<RoundedRectangleBorder>(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.0),
      ),
    ),
  ),
);

//////////////////////////////////////////////////////////////////////////
// TEXT BUTTON THEME (LIGHT/DARK MODES)
//////////////////////////////////////////////////////////////////////////
TextButtonThemeData milLightTextButtonTheme = TextButtonThemeData(
  style: ButtonStyle(
    padding: MaterialStateProperty.all<EdgeInsetsGeometry>(const EdgeInsets.all(0)),
    textStyle: MaterialStateProperty.all<TextStyle>(
      const TextStyle(fontWeight: FontWeight.bold),
    ),
    foregroundColor: MaterialStateProperty.all<Color>(CustomColors.statusInfo),
  ),
);
TextButtonThemeData milDarkTextButtonTheme = TextButtonThemeData(
  style: ButtonStyle(
    padding: MaterialStateProperty.all<EdgeInsetsGeometry>(const EdgeInsets.all(0)),
    textStyle: MaterialStateProperty.all<TextStyle>(
      const TextStyle(fontWeight: FontWeight.bold),
    ),
    foregroundColor: MaterialStateProperty.all<Color>(CustomColors.statusInfoDarkMode),
  ),
);

//////////////////////////////////////////////////////////////////////////
// BOTTOM NAVIGATION BAR THEME (LIGHT MODE)
//////////////////////////////////////////////////////////////////////////
BottomNavigationBarThemeData milLightBottomNavigationBarTheme = const BottomNavigationBarThemeData(
  backgroundColor: CustomColors.primaryNavBarLightMode,
  selectedItemColor: CustomColors.statusInfo,
  unselectedItemColor: Colors.white54,
  showUnselectedLabels: true,
);
