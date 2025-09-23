import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
    final Color onBackground = isLightMode ? Colors.black : Colors.white;
    final Color accentText = isLightMode
        ? const Color.fromARGB(255, 34, 34, 34)
        : const Color.fromARGB(255, 237, 223, 252);
    final Color logoTint = isLightMode
        ? const Color.fromARGB(120, 0, 0, 0)
        : const Color.fromARGB(150, 255, 255, 255);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          const SizedBox(height: 80),
          OutlinedButton.icon(
            onPressed: switchTheme,
            style: OutlinedButton.styleFrom(
              foregroundColor: onBackground,
              side: BorderSide(color: onBackground),
            ),
            icon: const Icon(Icons.settings),
            label: const Text('Switch Mode (Light/Dark)'),
          ),
          const SizedBox(height: 120),
          Image.asset(
            'assets/images/quiz-logo.png',
            width: 300,
            color: logoTint,
          ),
          const SizedBox(height: 80),
          Text(
            'Learn Flutter the fun way!',
            style: GoogleFonts.lato(color: accentText, fontSize: 24),
          ),
          const SizedBox(height: 30),
          OutlinedButton.icon(
            onPressed: startQuiz,
            style: OutlinedButton.styleFrom(
              foregroundColor: onBackground,
              side: BorderSide(color: onBackground),
            ),
            icon: const Icon(Icons.arrow_right_alt),
            label: const Text('Start Quiz!'),
          ),
        ],
      ),
    );
  }
}
