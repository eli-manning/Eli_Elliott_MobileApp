import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../data/chapter_data.dart';
import '../../providers/game_state.dart';
import '../../services/sfx.dart';
import '../../utils/chapter_palette.dart';
import '../../utils/color_utils.dart';
import '../quiz/quiz_screen.dart';
import '../study/chapter_study_screen.dart';

class ScrollScene extends StatefulWidget {
  const ScrollScene({super.key, required this.level});

  final int level;

  @override
  State<ScrollScene> createState() => _ScrollSceneState();
}

class _ScrollSceneState extends State<ScrollScene> {
  final GameState _gameState = GameState();
  bool _showQuiz = false;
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
  }

  @override
  Widget build(BuildContext context) {
    if (_showQuiz) {
      return QuizScene(
        level: widget.level,
        onComplete: () => setState(() => _showQuiz = false),
      );
    }

    final intro = chapterIntroForLevel(widget.level);
    final theme = chapterColor(widget.level);
    final padding = _isDesktop ? 40.0 : 20.0;
    final fontSize = _isDesktop ? 18.0 : 16.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E6),
      appBar: AppBar(
        title: Text('Chapter ${widget.level}'),
        backgroundColor: theme,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(padding),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: _isDesktop ? 800 : 600),
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.all(_isDesktop ? 40 : 30),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: faded(Colors.brown, 0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        intro.title,
                        style: TextStyle(
                          fontSize: _isDesktop ? 28 : 24,
                          fontWeight: FontWeight.bold,
                          color: theme,
                        ),
                      ),
                      SizedBox(height: _isDesktop ? 12 : 8),
                      Text(
                        intro.verse,
                        style: TextStyle(
                          fontSize: _isDesktop ? 18 : 16,
                          color: Colors.grey[700],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      SizedBox(height: _isDesktop ? 24 : 16),
                      Text(
                        intro.excerpt,
                        style: TextStyle(
                          fontSize: fontSize,
                          height: 1.6,
                          color: Colors.grey[800],
                        ),
                      ),
                      SizedBox(height: _isDesktop ? 32 : 24),
                      Container(
                        padding: EdgeInsets.all(_isDesktop ? 20 : 16),
                        decoration: BoxDecoration(
                          color: faded(theme, 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.workspace_premium,
                                color: theme, size: _isDesktop ? 32 : 24),
                            SizedBox(width: _isDesktop ? 16 : 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Reward: ${intro.token.name}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: theme,
                                      fontSize: _isDesktop ? 18 : 16,
                                    ),
                                  ),
                                  Text(
                                    intro.token.description,
                                    style: TextStyle(
                                      fontSize: _isDesktop ? 16 : 14,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(duration: 600.ms)
                    .scale(begin: const Offset(0.95, 0.95)),
                SizedBox(height: _isDesktop ? 40 : 30),
                _isDesktop
                    ? Row(
                        children: [
                          Expanded(
                            child: _buildActionButton(
                              icon: Icons.menu_book,
                              label: 'Study Deeply',
                              theme: theme,
                              onPressed: () {
                                Sfx.playPageTurn();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ChapterStudyScreen(level: widget.level),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: _buildActionButton(
                              icon: Icons.quiz,
                              label: 'Take Quiz',
                              theme: theme,
                              onPressed: () {
                                Sfx.playPageTurn();
                                setState(() => _showQuiz = true);
                              },
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          _buildActionButton(
                            icon: Icons.menu_book,
                            label: 'Study Deeply',
                            theme: theme,
                            onPressed: () {
                              Sfx.playPageTurn();
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ChapterStudyScreen(level: widget.level),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildActionButton(
                            icon: Icons.quiz,
                            label: 'Take Quiz',
                            theme: theme,
                            onPressed: () {
                              Sfx.playPageTurn();
                              setState(() => _showQuiz = true);
                            },
                          ),
                        ],
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color theme,
    required VoidCallback onPressed,
  }) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: _isDesktop ? 24 : 20),
      label: Text(
        label,
        style: TextStyle(fontSize: _isDesktop ? 18 : 16),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: theme,
        padding: EdgeInsets.symmetric(
          horizontal: _isDesktop ? 32 : 24,
          vertical: _isDesktop ? 20 : 16,
        ),
      ),
    );
  }
}
