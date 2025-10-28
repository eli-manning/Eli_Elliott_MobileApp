import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../utils/chapter_palette.dart';
import '../../../utils/color_utils.dart';

class LevelMarker extends StatelessWidget {
  const LevelMarker({
    super.key,
    required this.level,
    required this.unlocked,
    required this.pulseController,
    required this.size,
    this.onTap,
  });

  final int level;
  final bool unlocked;
  final AnimationController pulseController;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icon = _levelIcon(level);
    final color = unlocked ? chapterColor(level) : Colors.grey;
    final iconSize = size * 0.4;
    final fontSize = size * 0.2;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: 300.ms,
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: color,
            width: unlocked ? 3 : 2,
          ),
          boxShadow: [
            if (unlocked)
              BoxShadow(
                color: faded(color, 0.4),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: Stack(
          children: [
            if (unlocked)
              ScaleTransition(
                scale: Tween(begin: 1.0, end: 1.2).animate(
                  CurvedAnimation(
                    parent: pulseController,
                    curve: Curves.easeInOut,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: faded(color, 0.1),
                  ),
                ),
              ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: iconSize),
                  SizedBox(height: size * 0.05),
                  Text(
                    '$level',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: fontSize,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _levelIcon(int level) {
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
