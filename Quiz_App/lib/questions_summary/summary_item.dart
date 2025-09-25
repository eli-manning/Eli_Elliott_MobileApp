// lib/questions_summary/summary_item.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'question_identifier.dart';

class SummaryItem extends StatelessWidget {
  const SummaryItem(this.itemData, {super.key, required this.isLightMode});

  final Map<String, Object> itemData;
  final bool isLightMode;

  @override
  Widget build(BuildContext context) {
    final isCorrectAnswer =
        itemData['user_answer'] == itemData['correct_answer'];
    final questionTextColor = isLightMode ? Colors.black87 : Colors.white;
    final userAnswerColor = isLightMode
        ? const Color.fromARGB(255, 37, 37, 192)
        : const Color.fromARGB(255, 215, 74, 194);
    final correctAnswerColor = isLightMode
        ? Colors.green
        : const Color.fromARGB(255, 181, 255, 199);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QuestionIdentifier(
          isCorrectAnswer: isCorrectAnswer,
          questionIndex: itemData['question_index'] as int,
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                itemData['question'] as String,
                style: GoogleFonts.lato(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: questionTextColor,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                itemData['user_answer'] as String,
                style: TextStyle(color: userAnswerColor),
              ),
              Text(
                itemData['correct_answer'] as String,
                style: TextStyle(color: correctAnswerColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
