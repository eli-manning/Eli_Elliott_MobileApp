import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/game_state.dart';
import '../../utils/chapter_palette.dart';
import '../../utils/color_utils.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final GameState _gameState = GameState();
  late bool _isDesktop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isDesktop = MediaQuery.of(context).size.width > 600;
  }

  @override
  void initState() {
    super.initState();
    _gameState.addListener(_onStateChanged);
    _gameState.load();
  }

  @override
  void dispose() {
    _gameState.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() => setState(() {});

  Future<void> _resetProgress() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Progress'),
        content: const Text(
          'Are you sure you want to reset all your progress? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      _gameState.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final completion = _gameState.getCompletionPercentage();
    final totalScore = _gameState.getTotalScore();
    final tokensCount = _gameState.tokens.length;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: _isDesktop ? 220 : 200,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                'Your Journey',
                style: GoogleFonts.cinzelDecorative(
                  fontWeight: FontWeight.w600,
                ),
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF4A7C59), Color(0xFF2C5530)],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.all(_isDesktop ? 24 : 16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _isDesktop
                    ? Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              title: 'Chapters Completed',
                              value: '${_gameState.unlockedLevel - 1}/6',
                              icon: Icons.auto_stories,
                              color: Colors.blue,
                              isDesktop: _isDesktop,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: StatCard(
                              title: 'Virtue Tokens',
                              value: '$tokensCount',
                              icon: Icons.workspace_premium,
                              color: Colors.amber,
                              isDesktop: _isDesktop,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: StatCard(
                              title: 'Total Score',
                              value: '$totalScore',
                              icon: Icons.leaderboard,
                              color: Colors.green,
                              isDesktop: _isDesktop,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: StatCard(
                              title: 'Completion',
                              value: '${(completion * 100).round()}%',
                              icon: Icons.flag,
                              color: Colors.purple,
                              isDesktop: _isDesktop,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  title: 'Chapters Completed',
                                  value: '${_gameState.unlockedLevel - 1}/6',
                                  icon: Icons.auto_stories,
                                  color: Colors.blue,
                                  isDesktop: _isDesktop,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: StatCard(
                                  title: 'Virtue Tokens',
                                  value: '$tokensCount',
                                  icon: Icons.workspace_premium,
                                  color: Colors.amber,
                                  isDesktop: _isDesktop,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  title: 'Total Score',
                                  value: '$totalScore',
                                  icon: Icons.leaderboard,
                                  color: Colors.green,
                                  isDesktop: _isDesktop,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: StatCard(
                                  title: 'Completion',
                                  value: '${(completion * 100).round()}%',
                                  icon: Icons.flag,
                                  color: Colors.purple,
                                  isDesktop: _isDesktop,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                SizedBox(height: _isDesktop ? 32 : 24),
                Text(
                  'Chapter Progress',
                  style: TextStyle(
                    fontSize: _isDesktop ? 24 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: _isDesktop ? 20 : 16),
                ...List.generate(6, (index) {
                  final chapter = index + 1;
                  final score = _gameState.chapterScores[chapter] ?? 0;
                  final completed = _gameState.unlockedLevel > chapter;
                  final color = chapterColor(chapter);

                  return Card(
                    margin: EdgeInsets.only(bottom: _isDesktop ? 16 : 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: completed ? color : Colors.grey,
                        child: Text(
                          '$chapter',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        'Chapter $chapter',
                        style: TextStyle(fontSize: _isDesktop ? 18 : 16),
                      ),
                      subtitle: LinearProgressIndicator(
                        value: score / 100,
                        backgroundColor: Colors.grey[200],
                        color: color,
                      ),
                      trailing: Text(
                        '$score%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: _isDesktop ? 16 : 14,
                          color: color,
                        ),
                      ),
                    ),
                  );
                }),
                SizedBox(height: _isDesktop ? 32 : 24),
                Card(
                  color: faded(Colors.red, 0.05),
                  child: ListTile(
                    leading: Icon(
                      Icons.restart_alt,
                      color: Colors.red,
                      size: _isDesktop ? 32 : 24,
                    ),
                    title: Text(
                      'Reset Progress',
                      style: TextStyle(fontSize: _isDesktop ? 18 : 16),
                    ),
                    subtitle: Text(
                      'Start your journey over from the beginning',
                      style: TextStyle(fontSize: _isDesktop ? 16 : 14),
                    ),
                    trailing: FilledButton(
                      onPressed: _resetProgress,
                      style:
                          FilledButton.styleFrom(backgroundColor: Colors.red),
                      child: Text(
                        'Reset',
                        style: TextStyle(fontSize: _isDesktop ? 16 : 14),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.isDesktop,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(isDesktop ? 20 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: isDesktop ? 36 : 32),
            SizedBox(height: isDesktop ? 16 : 12),
            Text(
              value,
              style: TextStyle(
                fontSize: isDesktop ? 28 : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: isDesktop ? 8 : 4),
            Text(
              title,
              style: TextStyle(
                color: Colors.grey,
                fontSize: isDesktop ? 14 : 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
