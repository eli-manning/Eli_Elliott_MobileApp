import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:adv_basics/theme_colors.dart';

class StartScreen extends StatelessWidget {
  const StartScreen(
    this.startQuiz,
    this.switchTheme, {
    super.key,
    required this.isLightMode, 
  });

  final void Function() startQuiz;
  final void Function() switchTheme;
  final bool isLightMode; 

  @override
  Widget build(context) {
    final onBg = AppTheme.onBackground(isLightMode);
    final accent = AppTheme.accentText(isLightMode);
    final logo = AppTheme.logoTint(isLightMode);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          const SizedBox(height: 80),
          OutlinedButton.icon(
            onPressed: switchTheme,
            style: OutlinedButton.styleFrom(
              foregroundColor: onBg,
              side: BorderSide(color: onBg), 
            ),
            icon: const Icon(Icons.settings),
            label: Text(isLightMode ? 'Dark Mode' : 'Light Mode'),
          ),
          const SizedBox(height: 120),
          Image.asset('assets/images/quiz-logo.png', width: 300, color: logo),
          const SizedBox(height: 80),
          Text(
            'Learn Flutter the fun way!',
            style: GoogleFonts.lato(color: accent, fontSize: 24),
          ),
          const SizedBox(height: 30),
          OutlinedButton.icon(
            onPressed: startQuiz,
            style: OutlinedButton.styleFrom(
              foregroundColor: onBg,
              side: BorderSide(color: onBg),
            ),
            icon: const Icon(Icons.arrow_right_alt),
            label: const Text('Start Quiz!'),
          ),
        ],
      ),
    );
  }
}
