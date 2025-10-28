import 'package:flutter/material.dart';

import '../../data/chapter_data.dart';
import '../../utils/chapter_palette.dart';

class ChapterStudyScreen extends StatelessWidget {
  const ChapterStudyScreen({super.key, required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 600;
    final intro = chapterIntroForLevel(level);
    final content = chapterStudyContentForLevel(level);
    final color = chapterColor(level);

    return Scaffold(
      appBar: AppBar(
        title: Text('Chapter $level Study'),
        backgroundColor: color,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(isDesktop ? 24 : 16),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isDesktop ? 900 : 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(isDesktop ? 30 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          intro.title,
                          style: TextStyle(
                            fontSize: isDesktop ? 28 : 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: isDesktop ? 12 : 8),
                        Text(
                          intro.verse,
                          style: TextStyle(
                            fontSize: isDesktop ? 18 : 16,
                            color: Colors.grey,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: isDesktop ? 24 : 20),
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(isDesktop ? 30 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Scripture Passage',
                          style: TextStyle(
                            fontSize: isDesktop ? 22 : 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: isDesktop ? 16 : 12),
                        Text(
                          content.scripture,
                          style: TextStyle(
                            fontSize: isDesktop ? 18 : 16,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: isDesktop ? 24 : 20),
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(isDesktop ? 30 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Key Themes',
                          style: TextStyle(
                            fontSize: isDesktop ? 22 : 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: isDesktop ? 16 : 12),
                        ...content.themes.map(
                          (theme) => Padding(
                            padding: EdgeInsets.symmetric(
                                vertical: isDesktop ? 6 : 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.arrow_forward_ios,
                                  size: isDesktop ? 18 : 16,
                                  color: Colors.grey,
                                ),
                                SizedBox(width: isDesktop ? 12 : 8),
                                Expanded(
                                  child: Text(
                                    theme,
                                    style: TextStyle(
                                      fontSize: isDesktop ? 16 : 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: isDesktop ? 24 : 20),
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(isDesktop ? 30 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Personal Application',
                          style: TextStyle(
                            fontSize: isDesktop ? 22 : 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: isDesktop ? 16 : 12),
                        Text(
                          content.application,
                          style: TextStyle(
                            fontSize: isDesktop ? 18 : 16,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
