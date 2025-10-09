import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:adv_basics/app_theme.dart';

class QuizProgress extends StatelessWidget {
  const QuizProgress({
    super.key,
    required this.current,
    required this.total,
    required this.isLightMode,
  });

  final int current;
  final int total;
  final bool isLightMode;

  @override
  Widget build(BuildContext context) {
    final fraction = total == 0 ? 0.0 : (current / total);

    final textColor = AppTheme.onBackground(isLightMode).withOpacity(0.7);
    final fillColor = isLightMode
        ? const Color.fromARGB(255, 37, 37, 192)
        : const Color.fromARGB(255, 215, 74, 194);
    final trackColor = isLightMode
        ? const Color.fromARGB(255, 56, 56, 56)
        : const Color.fromARGB(255, 255, 255, 255);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Question ${current + 1} of $total',
              style: GoogleFonts.lato(color: textColor, fontSize: 14),
            ),
            Text(
              '${(fraction * 100).round()}%',
              style: GoogleFonts.lato(color: textColor, fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: fraction.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: trackColor,
            valueColor: AlwaysStoppedAnimation<Color>(fillColor),
          ),
        ),
      ],
    );
  }
}
