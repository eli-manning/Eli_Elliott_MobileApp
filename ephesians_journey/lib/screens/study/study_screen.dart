import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/chapter_data.dart';
import '../../services/sfx.dart';
import '../../utils/chapter_palette.dart';
import '../../utils/color_utils.dart';
import 'chapter_study_screen.dart';

class StudyScreen extends StatelessWidget {
  const StudyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 600;
    final crossAxisCount = isDesktop ? 3 : 2;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: isDesktop ? 180 : 150,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                'Study Library',
                style: GoogleFonts.cinzelDecorative(
                  fontWeight: FontWeight.w600,
                ),
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2C5530), Color(0xFF4A7C59)],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.all(isDesktop ? 24 : 16),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: isDesktop ? 20 : 16,
                mainAxisSpacing: isDesktop ? 20 : 16,
                childAspectRatio: 1.0,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final level = index + 1;
                  return ChapterCard(level: level, isDesktop: isDesktop);
                },
                childCount: 6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChapterCard extends StatelessWidget {
  const ChapterCard({super.key, required this.level, required this.isDesktop});

  final int level;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final intro = chapterIntroForLevel(level);
    final color = chapterColor(level);

    return Card(
      elevation: 4,
      child: InkWell(
        onTap: () {
          Sfx.playPageTurn();
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ChapterStudyScreen(level: level),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                faded(color, 0.1),
                faded(color, 0.05),
              ],
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(isDesktop ? 20 : 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.all(isDesktop ? 12 : 8),
                  decoration: BoxDecoration(
                    color: faded(color, 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _chapterIcon(level),
                    color: color,
                    size: isDesktop ? 28 : 24,
                  ),
                ),
                SizedBox(height: isDesktop ? 16 : 12),
                Text(
                  'Chapter $level',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontSize: isDesktop ? 16 : 14,
                  ),
                ),
                SizedBox(height: isDesktop ? 8 : 4),
                Text(
                  intro.title,
                  style: TextStyle(
                    fontSize: isDesktop ? 14 : 12,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: isDesktop ? 8 : 4),
                Text(
                  intro.verse,
                  style: TextStyle(
                    fontSize: isDesktop ? 12 : 10,
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _chapterIcon(int level) {
    switch (level) {
      case 1:
        return Icons.lightbulb_outline;
      case 2:
        return Icons.favorite_outline;
      case 3:
        return Icons.people_outline;
      case 4:
        return Icons.flag_outlined;
      case 5:
        return Icons.directions_walk;
      case 6:
        return Icons.security_outlined;
      default:
        return Icons.help_outline;
    }
  }
}
