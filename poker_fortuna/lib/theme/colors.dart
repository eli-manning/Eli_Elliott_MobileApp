// -----------------------------------------------------------------------
// Filename: colors.dart
// Original Author: Dan Grissom
// Creation Date: 5/18/2024
// Copyright: (c) 2024 CSC322
// Description: This file contains all of the custom colors used in the
//              MIC app.

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////
// Flutter external package imports
import 'package:flutter/material.dart';

//////////////////////////////////////////////////////////////////////////
// Class definition
//////////////////////////////////////////////////////////////////////////
class CustomColors {
  // Custom colors
  static const Color statusError = Color.fromARGB(255, 130, 40, 40);
  static const Color statusWarning = Color.fromARGB(255, 126, 130, 40);
  static const Color statusSuccess = Color.fromARGB(255, 40, 130, 76);

  /// Rich gold accent used across the interface.
  static const Color statusInfo = Color(0xFFD4AF37);

  /// Lighter gold for highlights against darker backgrounds.
  static const Color statusInfoDarkMode = Color(0xFFE9C969);

  /// Deep bronze surface tone for cards and panels.
  static const Color offWhite = Color(0xFF241E12);

  /// Charcoal backdrop for navigation elements and toolbars.
  static const Color cloudGrey = Color(0xFF12100B);

  static const Color primaryBackgroundLightMode = Color(0xFF080704);
  static const Color primaryBackgroundDarkMode = Color(0xFF050403);
  static const Color primaryNavBarLightMode = Color(0xFF14110B);
  static const Color primaryNavBarDarkMode = Color(0xFF0C0905);
}
