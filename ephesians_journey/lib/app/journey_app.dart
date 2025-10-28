import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'shell.dart';

class JourneyApp extends StatelessWidget {
  const JourneyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF8A6B3D),
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: 'Ephesians Quest',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F0E6),
        textTheme: GoogleFonts.merriweatherTextTheme(),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF8A6B3D),
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 8,
        ),
      ),
      home: const Shell(),
    );
  }
}
