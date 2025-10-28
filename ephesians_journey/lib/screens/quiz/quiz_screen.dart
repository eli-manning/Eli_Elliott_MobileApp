import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../data/chapter_data.dart';
import '../../data/quiz_questions.dart';
import '../../providers/game_state.dart';
import '../../services/sfx.dart';
import '../../utils/color_utils.dart';
import 'widgets/quiz_complete_dialog.dart';

class QuizScene extends StatefulWidget {
  const QuizScene({
    super.key,
    required this.level,
    required this.onComplete,
  });

  final int level;
  final VoidCallback onComplete;

  @override
  State<QuizScene> createState() => _QuizSceneState();
}

class _QuizSceneState extends State<QuizScene> {
  final GameState _gameState = GameState();
  late final List<QuizQuestion> _questions;
  int _currentQuestionIndex = 0;
  int _score = 0;
  int? _selectedAnswer;
  bool _showResult = false;
  late final ConfettiController _confettiController;
  late bool _isDesktop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isDesktop = MediaQuery.of(context).size.width > 600;
  }

  @override
  void initState() {
    super.initState();
    _gameState.load();
    _questions = questionsForLevel(widget.level);
    _confettiController = ConfettiController(duration: 2.seconds);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _confettiController.dispose();
    });
    super.dispose();
  }

  void _selectAnswer(int index) {
    if (_showResult) return;
    setState(() => _selectedAnswer = index);
  }

  Future<void> _submitAnswer() async {
    if (_selectedAnswer == null) return;

    final question = _questions[_currentQuestionIndex];
    final isCorrect = _selectedAnswer == question.correctIndex;

    setState(() => _showResult = true);
    if (isCorrect) {
      _score += 1;
      Sfx.playCorrect();
    } else {
      Sfx.playStamp();
    }

    await Future<void>.delayed(1.seconds);

    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex += 1;
        _selectedAnswer = null;
        _showResult = false;
      });
    } else {
      await _showCompletionDialog();
    }
  }

  Future<void> _showCompletionDialog() async {
    final passed = _score >= (_questions.length * 0.7).ceil();
    final ChapterToken? earnedToken =
        passed ? chapterTokenForLevel(widget.level) : null;

    if (passed) {
      await _gameState.updateScore(
          widget.level, (_score / _questions.length * 100).round());
      await _gameState.unlockNext();
      if (earnedToken != null) {
        await _gameState.awardToken(
          'Chapter ${widget.level}',
          earnedToken.name,
          earnedToken.description,
        );
      }
      _confettiController.play();
      Sfx.playUnlock();
    } else {
      await _gameState.updateScore(
        widget.level,
        (_score / _questions.length * 100).round(),
      );
    }

    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => QuizCompleteDialog(
        score: _score,
        total: _questions.length,
        level: widget.level,
        earnedToken: earnedToken,
        confettiController: _confettiController,
        onClose: () {
          Navigator.of(context).pop();
          widget.onComplete();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final question = _questions[_currentQuestionIndex];
    final progress = (_currentQuestionIndex + 1) / _questions.length;
    final padding = _isDesktop ? 40.0 : 20.0;

    return Scaffold(
      appBar: AppBar(
        title: Text('Chapter ${widget.level} Quiz'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.grey[300],
            color: const Color(0xFF8A6B3D),
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(padding),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: _isDesktop ? 700 : 500),
            child: Column(
              children: [
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: EdgeInsets.all(_isDesktop ? 30 : 20),
                    child: Column(
                      children: [
                        Text(
                          'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                            fontSize: _isDesktop ? 18 : 16,
                          ),
                        ),
                        SizedBox(height: _isDesktop ? 16 : 12),
                        Text(
                          question.question,
                          style: TextStyle(
                            fontSize: _isDesktop ? 22 : 18,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: _isDesktop ? 32 : 24),
                Expanded(
                  child: ListView.builder(
                    itemCount: question.answers.length,
                    itemBuilder: (context, index) {
                      final isSelected = _selectedAnswer == index;
                      final isCorrect = index == question.correctIndex;

                      Color? backgroundColor;
                      if (_showResult) {
                        if (isCorrect) {
                          backgroundColor = faded(Colors.green, 0.1);
                        } else if (isSelected && !isCorrect) {
                          backgroundColor = faded(Colors.red, 0.1);
                        }
                      }

                      return AnimatedContainer(
                        duration: 300.ms,
                        margin: EdgeInsets.only(bottom: _isDesktop ? 16 : 12),
                        child: Card(
                          color: backgroundColor,
                          elevation: isSelected ? 4 : 1,
                          child: ListTile(
                            leading:
                                _buildAnswerIcon(index, question.correctIndex),
                            title: Text(
                              question.answers[index],
                              style: TextStyle(fontSize: _isDesktop ? 18 : 16),
                            ),
                            onTap: () => _selectAnswer(index),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: isSelected
                                  ? BorderSide(
                                      color: _showResult
                                          ? (isCorrect
                                              ? Colors.green
                                              : Colors.red)
                                          : Colors.blue,
                                      width: 2,
                                    )
                                  : BorderSide.none,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (_showResult) ...[
                  SizedBox(height: _isDesktop ? 24 : 16),
                  Card(
                    color: faded(Colors.blue, 0.05),
                    child: Padding(
                      padding: EdgeInsets.all(_isDesktop ? 24 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Explanation:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                              fontSize: _isDesktop ? 18 : 16,
                            ),
                          ),
                          SizedBox(height: _isDesktop ? 12 : 8),
                          Text(
                            question.explanation,
                            style: TextStyle(
                              fontSize: _isDesktop ? 16 : 14,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _submitAnswer,
                  style: FilledButton.styleFrom(
                    minimumSize: Size(double.infinity, _isDesktop ? 56 : 48),
                  ),
                  child: Text(
                    _currentQuestionIndex == _questions.length - 1
                        ? 'Finish Quiz'
                        : 'Submit Answer',
                    style: TextStyle(fontSize: _isDesktop ? 18 : 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerIcon(int index, int correctIndex) {
    final iconSize = _isDesktop ? 28.0 : 24.0;

    if (!_showResult) {
      return Container(
        width: iconSize,
        height: iconSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey),
        ),
      );
    }

    if (index == correctIndex) {
      return Container(
        width: iconSize,
        height: iconSize,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.green,
        ),
        child: Icon(Icons.check, color: Colors.white, size: iconSize * 0.6),
      );
    } else if (index == _selectedAnswer) {
      return Container(
        width: iconSize,
        height: iconSize,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.red,
        ),
        child: Icon(Icons.close, color: Colors.white, size: iconSize * 0.6),
      );
    }

    return Container(
      width: iconSize,
      height: iconSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey),
      ),
    );
  }
}
