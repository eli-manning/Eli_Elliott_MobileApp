import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../providers/game_state.dart';
import '../../services/sfx.dart';
import '../../utils/color_utils.dart';
import 'map_layout.dart';
import 'scroll_scene.dart';
import 'widgets/ancient_map_painter.dart';
import 'widgets/level_marker.dart';

class MapHubScreen extends StatefulWidget {
  const MapHubScreen({super.key});

  @override
  State<MapHubScreen> createState() => _MapHubScreenState();
}

class _MapHubScreenState extends State<MapHubScreen>
    with SingleTickerProviderStateMixin {
  final GameState _gameState = GameState();
  late final AnimationController _pulseController;
  late final ConfettiController _confettiController;
  late bool _isDesktop;
  late int _lastUnlockedLevel;
  bool _bootstrapped = false;

  @override
  void initState() {
    super.initState();
    _gameState.addListener(_onStateChanged);
    _gameState.load();

    _pulseController = AnimationController(
      vsync: this,
      duration: 1500.ms,
    )..repeat(reverse: true);

    _confettiController = ConfettiController(duration: 2.seconds);
    _lastUnlockedLevel = _gameState.unlockedLevel;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isDesktop = MediaQuery.of(context).size.width > 800;
  }

  @override
  void dispose() {
    _gameState.removeListener(_onStateChanged);
    _pulseController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (!_bootstrapped) {
      _bootstrapped = true;
      _lastUnlockedLevel = _gameState.unlockedLevel;
      if (mounted) setState(() {});
      return;
    }

    final unlocked = _gameState.unlockedLevel;
    final leveledUp = unlocked > _lastUnlockedLevel;
    _lastUnlockedLevel = unlocked;

    if (leveledUp) {
      _confettiController.play();
    }

    if (mounted) setState(() {});
  }

  void _openLevel(int level) {
    Sfx.playPageTurn();
    Navigator.of(context)
        .push(
          PageRouteBuilder(
            pageBuilder: (_, animation, __) => ScrollScene(level: level),
            transitionsBuilder: (_, animation, __, child) =>
                FadeTransition(opacity: animation, child: child),
          ),
        )
        .then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topLeft,
              radius: 1.5,
              colors: [Color(0xFFF7EBD3), Color(0xFFE8D5B5)],
            ),
          ),
        ),
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final points = mapPoints(constraints, _isDesktop);
              final markerSize = _isDesktop ? 80.0 : 60.0;

              return Stack(
                children: [
                  CustomPaint(
                    painter: AncientMapPainter(
                      points: points,
                      unlockedLevel: _gameState.unlockedLevel,
                    ),
                  ),
                  ...List.generate(points.length, (index) {
                    final level = index + 1;
                    final point = points[index];
                    final unlocked = _gameState.unlockedLevel >= level;

                    return Positioned(
                      left: point.dx - markerSize / 2,
                      top: point.dy - markerSize / 2,
                      child: LevelMarker(
                        level: level,
                        unlocked: unlocked,
                        pulseController: _pulseController,
                        size: markerSize,
                        onTap: unlocked ? () => _openLevel(level) : null,
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirection: -pi / 2,
            emissionFrequency: 0.05,
            numberOfParticles: 20,
            maxBlastForce: 20,
            minBlastForce: 15,
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: _buildActionBar(),
        ),
      ],
    );
  }

  Widget _buildActionBar() {
    final completion = _gameState.getCompletionPercentage();
    final completedText = _gameState.unlockedLevel > 6
        ? 'All chapters completed!'
        : 'Chapters Complete: ${_gameState.unlockedLevel - 1} of 6';

    return Card(
      elevation: 8,
      color: faded(Colors.white, 0.9),
      child: Padding(
        padding: EdgeInsets.all(_isDesktop ? 20 : 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Progress',
                    style: GoogleFonts.cinzelDecorative(
                      fontWeight: FontWeight.w600,
                      fontSize: _isDesktop ? 16 : 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: completion,
                    backgroundColor: Colors.grey[300],
                    color: const Color(0xFF8A6B3D),
                    minHeight: 8,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    completedText,
                    style: TextStyle(
                      fontSize: _isDesktop ? 14 : 12,
                      color: Colors.grey,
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
}
