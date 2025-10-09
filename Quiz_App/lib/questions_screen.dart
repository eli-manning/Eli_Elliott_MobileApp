import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:adv_basics/answer_button.dart';
import 'package:adv_basics/data/questions.dart';
import 'package:adv_basics/quiz_progress.dart';
import 'package:adv_basics/back_button.dart';

class QuestionsScreen extends StatefulWidget {
  const QuestionsScreen({
    super.key,
    required this.onSelectAnswer,
    required this.isLightMode,
    required this.onBack
  });

  
  final void Function(String answer) onSelectAnswer;
  final bool isLightMode;
  final void Function() onBack;

  @override
  State<QuestionsScreen> createState() {
    return _QuestionsScreenState();
  }
}

class _QuestionsScreenState extends State<QuestionsScreen> {
  var currentQuestionIndex = 0;

  answerQuestion(String selectedAnswer) {
    widget.onSelectAnswer(selectedAnswer);
    setState(() {
      currentQuestionIndex++;
    });
  }

  onBack() {
    widget.onBack();
    setState(() {
      if (currentQuestionIndex != 0) {
      currentQuestionIndex--;
      }
    });
  }

  @override
  Widget build(context) {
    final currentQuestion = questions[currentQuestionIndex];
    final questionColor = widget.isLightMode
        ? const Color.fromARGB(255, 37, 37, 192)
        : const Color.fromARGB(255, 215, 74, 194);

    return SizedBox(
      width: double.infinity,
      child: Container(
        margin: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            QuizProgress(
              current: currentQuestionIndex,
              total: questions.length,
              isLightMode: widget.isLightMode,
            ),
            const SizedBox(height: 30),
            Text(
              currentQuestion.text,
              style: GoogleFonts.lato(
                color: questionColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            ...currentQuestion.shuffledAnswers.map((answer) {
              return AnswerButton(
                answerText: answer,
                onTap: () {
                  answerQuestion(answer);
                },
              );
            }),
            const SizedBox(height: 30),

            GoBackButton(
              onTap: onBack,
              isLightMode: widget.isLightMode,
            ),

          ],
        ),
      ),
    );
  }
}
