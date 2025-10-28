import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../../../data/chapter_data.dart';
import '../../../services/sfx.dart';
import '../../../utils/color_utils.dart';

class QuizCompleteDialog extends StatelessWidget {
  const QuizCompleteDialog({
    super.key,
    required this.score,
    required this.total,
    required this.level,
    required this.confettiController,
    required this.onClose,
    this.earnedToken,
  });

  final int score;
  final int total;
  final int level;
  final ChapterToken? earnedToken;
  final ConfettiController confettiController;
  final VoidCallback onClose;

  bool get passed => score >= (total * 0.7).ceil();

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 600;
    final percentage = ((score / total) * 100).round();

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: confettiController,
              blastDirection: -pi / 2,
              emissionFrequency: 0.05,
              numberOfParticles: 30,
              maxBlastForce: 25,
              minBlastForce: 20,
            ),
          ),
          Card(
            elevation: 16,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Container(
              width: isDesktop ? 500 : 350,
              padding: EdgeInsets.all(isDesktop ? 40 : 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    passed ? Icons.celebration : Icons.school,
                    size: isDesktop ? 80 : 64,
                    color: passed ? Colors.amber : Colors.blue,
                  ),
                  SizedBox(height: isDesktop ? 24 : 20),
                  Text(
                    passed ? 'Chapter Complete!' : 'Keep Studying',
                    style: TextStyle(
                      fontSize: isDesktop ? 28 : 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: isDesktop ? 20 : 16),
                  Text(
                    'Score: $score/$total ($percentage%)',
                    style: TextStyle(
                      fontSize: isDesktop ? 22 : 18,
                      color: passed ? Colors.green : Colors.orange,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: isDesktop ? 24 : 20),
                  if (passed && earnedToken != null) ...[
                    Container(
                      padding: EdgeInsets.all(isDesktop ? 20 : 16),
                      decoration: BoxDecoration(
                        color: faded(Colors.amber, 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.workspace_premium,
                              color: Colors.amber, size: isDesktop ? 32 : 24),
                          SizedBox(width: isDesktop ? 16 : 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Earned: ${earnedToken!.name}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: isDesktop ? 18 : 16,
                                  ),
                                ),
                                Text(
                                  earnedToken!.description,
                                  style: TextStyle(
                                    fontSize: isDesktop ? 16 : 14,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isDesktop ? 20 : 16),
                  ],
                  if (!passed) ...[
                    Text(
                      'Review the chapter and try again to earn your token!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: isDesktop ? 16 : 14,
                      ),
                    ),
                    SizedBox(height: isDesktop ? 20 : 16),
                  ],
                  FilledButton(
                    onPressed: () {
                      Sfx.playStamp();
                      onClose();
                    },
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 32 : 24,
                        vertical: isDesktop ? 16 : 12,
                      ),
                    ),
                    child: Text(
                      'Continue Journey',
                      style: TextStyle(fontSize: isDesktop ? 18 : 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
