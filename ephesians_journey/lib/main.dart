import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:just_audio/just_audio.dart';
import 'package:confetti/confetti.dart';
import 'package:audio_session/audio_session.dart';

void main() {
  runApp(const JourneyApp());
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
}
List<Offset> _mapPoints(BoxConstraints c, bool desktop) {
  if (desktop) {
    return [
      Offset(c.maxWidth * 0.12, c.maxHeight * 0.28),
      Offset(c.maxWidth * 0.32, c.maxHeight * 0.12),
      Offset(c.maxWidth * 0.60, c.maxHeight * 0.28),
      Offset(c.maxWidth * 0.80, c.maxHeight * 0.52),
      Offset(c.maxWidth * 0.48, c.maxHeight * 0.72),
      Offset(c.maxWidth * 0.18, c.maxHeight * 0.58),
    ];
  } else {
    return [
      Offset(c.maxWidth * 0.20, c.maxHeight * 0.25),
      Offset(c.maxWidth * 0.40, c.maxHeight * 0.15),
      Offset(c.maxWidth * 0.65, c.maxHeight * 0.30),
      Offset(c.maxWidth * 0.75, c.maxHeight * 0.55),
      Offset(c.maxWidth * 0.50, c.maxHeight * 0.70),
      Offset(c.maxWidth * 0.25, c.maxHeight * 0.60),
    ];
  }
}

class JourneyApp extends StatelessWidget {
  const JourneyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF8A6B3D),
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: 'Ephesians Quest',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F0E6),
        textTheme: GoogleFonts.merriweatherTextTheme(),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF8A6B3D),
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 8,
        ),
      ),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with SingleTickerProviderStateMixin {
  int _index = 0;
  late AnimationController _animationController;

  final _pages = [
    const MapHub(),
    const InventoryScreen(),
    const StudyScreen(),
    const ProgressScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: 300.ms)
      ..value = 1.0;
    Sfx.init().then((_) => Sfx.playAmbient());
  }

  @override
  void dispose() {
    _animationController.dispose();
    Sfx.stopAmbient();
    super.dispose();
  }

  void _onTabTapped(int index) {
    _animationController.forward(from: 0.0);
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_stories, size: isDesktop ? 32 : 28),
            SizedBox(width: isDesktop ? 16 : 12),
            Text(
              'EPHESIANS QUEST',
              style: GoogleFonts.cinzelDecorative(
                fontWeight: FontWeight.w700,
                fontSize: isDesktop ? 24 : 20,
                letterSpacing: 2, // keep any spacing you want
                fontFeatures: const [
                  FontFeature.disable('kern'), // <-- stop the “HE” squeeze
                  // FontFeature.disable('liga'), // optional if you see funky ligatures
                ],
              ),
            )
          ],
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: FadeTransition(
        opacity: _animationController,
        child: _pages[_index],
      ),
      bottomNavigationBar:
          isDesktop ? _buildDesktopNavigation() : _buildMobileNavigation(),
    );
  }

  Widget _buildMobileNavigation() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.brown[800]!.withOpacity(0.3),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onTabTapped,
        backgroundColor: const Color(0xFF8A6B3D),
        indicatorColor: const Color(0xFF6B4F2D),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Journey',
          ),
          NavigationDestination(
            icon: Icon(Icons.workspace_premium_outlined),
            selectedIcon: Icon(Icons.workspace_premium),
            label: 'Rewards',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Study',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Progress',
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF8A6B3D),
        boxShadow: [
          BoxShadow(
            color: Colors.brown[800]!.withOpacity(0.3),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _DesktopNavItem(
              icon: Icons.explore,
              label: 'Journey',
              isSelected: _index == 0,
              onTap: () => _onTabTapped(0),
            ),
            _DesktopNavItem(
              icon: Icons.workspace_premium,
              label: 'Rewards',
              isSelected: _index == 1,
              onTap: () => _onTabTapped(1),
            ),
            _DesktopNavItem(
              icon: Icons.menu_book,
              label: 'Study',
              isSelected: _index == 2,
              onTap: () => _onTabTapped(2),
            ),
            _DesktopNavItem(
              icon: Icons.insights,
              label: 'Progress',
              isSelected: _index == 3,
              onTap: () => _onTabTapped(3),
            ),
          ],
        ),
      ),
    );
  }
}

class _DesktopNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _DesktopNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6B4F2D) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GameState extends ChangeNotifier {
  static const _kUnlockedKey = 'ephesians_unlocked_level';
  static const _kTokensKey = 'ephesians_tokens';
  static const _kScoresKey = 'ephesians_scores';

  int unlockedLevel = 1;
  final Map<String, String> tokens = {};
  final Map<int, int> chapterScores = {};

  static final GameState _instance = GameState._internal();
  GameState._internal();
  factory GameState() => _instance;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    unlockedLevel = prefs.getInt(_kUnlockedKey) ?? 1;

    final tokenList = prefs.getStringList(_kTokensKey) ?? [];
    tokens.clear();
    for (final token in tokenList) {
      final parts = token.split('|');
      if (parts.length == 2) {
        tokens[parts[0]] = parts[1];
      }
    }

    final scoreList = prefs.getStringList(_kScoresKey) ?? [];
    chapterScores.clear();
    for (final score in scoreList) {
      final parts = score.split(':');
      if (parts.length == 2) {
        chapterScores[int.parse(parts[0])] = int.parse(parts[1]);
      }
    }

    notifyListeners();
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kUnlockedKey, unlockedLevel);

    final tokenList = tokens.entries.map((e) => '${e.key}|${e.value}').toList();
    await prefs.setStringList(_kTokensKey, tokenList);

    final scoreList =
        chapterScores.entries.map((e) => '${e.key}:${e.value}').toList();
    await prefs.setStringList(_kScoresKey, scoreList);
  }

Future<void> unlockNext() async {
    if (unlockedLevel < 7) {
      // allow going to 7 (means “all done”)
      unlockedLevel += 1;
      await save();
      notifyListeners();
    }
  }

  Future<void> awardToken(
      String chapter, String token, String description) async {
    tokens[token] = description;
    await save();
    notifyListeners();
  }

  Future<void> updateScore(int chapter, int score) async {
    chapterScores[chapter] = score;
    await save();
    notifyListeners();
  }

  int getTotalScore() {
    return chapterScores.values.fold(0, (sum, score) => sum + score);
  }

  double getCompletionPercentage() {
    return (unlockedLevel - 1) / 6;
  }
}

class Sfx {
  static AudioPlayer? _ambient;
  static AudioPlayer? _pageTurn;
  static AudioPlayer? _correct;
  static AudioPlayer? _stamp;
  static AudioPlayer? _unlock;

  static DateTime _lastPageTurn = DateTime.fromMillisecondsSinceEpoch(0);

  static Future<void> init() async {
    final session = await AudioSession.instance;
    // Speech = foreground-only, respects mute switch; change to music() if you want bg audio.
    await session.configure(AudioSessionConfiguration.speech());

    _ambient = AudioPlayer();
    _pageTurn = AudioPlayer();
    _correct = AudioPlayer();
    _stamp = AudioPlayer();
    _unlock = AudioPlayer();

    await Future.wait([
      _safeSetAsset(_ambient!, 'assets/audio/ambient.mp3'),
      _safeSetAsset(_pageTurn!, 'assets/audio/page_turn.mp3'),
      _safeSetAsset(_correct!, 'assets/audio/correct.mp3'),
      _safeSetAsset(_stamp!, 'assets/audio/stamp.mp3'),
      _safeSetAsset(_unlock!, 'assets/audio/unlock.mp3'),
    ]);

    _ambient!.setVolume(0.15);
    _ambient!.setLoopMode(LoopMode.all);
  }

  static Future<void> dispose() async {
    // Stop first to avoid OperationStopped during dispose on iOS
    await _ambient?.stop();
    await Future.wait([
      _ambient?.dispose() ?? Future.value(),
      _pageTurn?.dispose() ?? Future.value(),
      _correct?.dispose() ?? Future.value(),
      _stamp?.dispose() ?? Future.value(),
      _unlock?.dispose() ?? Future.value(),
    ]);
    _ambient = _pageTurn = _correct = _stamp = _unlock = null;
  }

  static Future<void> playAmbient() async {
    if (_ambient == null) return;
    if (!(_ambient!.playing)) {
      try {
        await _ambient!.play();
      } catch (e) {
        await _recoverAnd(() => playAmbient());
      }
    }
  }

  static Future<void> stopAmbient() async {
    try {
      await _ambient?.stop();
    } catch (_) {}
  }

  static Future<void> playPageTurn() async {
    final now = DateTime.now();
    if (now.difference(_lastPageTurn).inMilliseconds < 150) return;
    _lastPageTurn = now;
    await _playOneShot(_pageTurn, 'assets/audio/page_turn.mp3',
        assign: (p) => _pageTurn = p);
  }

  static Future<void> playCorrect() async =>
      _playOneShot(_correct, 'assets/audio/correct.mp3',
          assign: (p) => _correct = p);

  static Future<void> playStamp() async =>
      _playOneShot(_stamp, 'assets/audio/stamp.mp3', assign: (p) => _stamp = p);

  static Future<void> playUnlock() async =>
      _playOneShot(_unlock, 'assets/audio/unlock.mp3',
          assign: (p) => _unlock = p);

  // ---- helpers ----

  static Future<void> _playOneShot(AudioPlayer? player, String asset,
      {required void Function(AudioPlayer) assign}) async {
    if (player == null) {
      final np = AudioPlayer();
      assign(np);
      await _safeSetAsset(np, asset);
      player = np;
    }
    try {
      if (player.playing) await player.seek(Duration.zero);
      await player.play();
    } catch (e) {
      await _recoverAnd(() async {
        final np = AudioPlayer();
        assign(np);
        await _safeSetAsset(np, asset);
        await np.play();
      }, error: e);
    }
  }

  static Future<void> _safeSetAsset(AudioPlayer p, String asset) async {
    try {
      await p.setAsset(asset);
    } on PlayerException catch (e) {
      // just_audio surfaces AVFoundation codes in message; -11849 => Operation Stopped
      if ((e.message ?? '').contains('-11849') ||
          (e.message ?? '').contains('Operation Stopped')) {
        await p.stop();
        // try once more after a brief microtask to let native tear down complete
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await p.setAsset(asset);
      } else {
        rethrow;
      }
    }
  }

  static Future<void> _recoverAnd(Future<void> Function() action,
      {Object? error}) async {
    // Tiny grace period lets AVPlayer finish aborting the previous op
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await action();
  }
}

class MapHub extends StatefulWidget {
  const MapHub({super.key});

  @override
  State<MapHub> createState() => _MapHubState();
}

class _MapHubState extends State<MapHub> with SingleTickerProviderStateMixin {
  final GameState gameState = GameState();
  late AnimationController _pulseController;
  late ConfettiController _confettiController;
  late bool _isDesktop;

  @override
  void initState() {
    super.initState();
    gameState.addListener(_onStateChanged);
    gameState.load();

    _pulseController = AnimationController(
      vsync: this,
      duration: 1500.ms,
    )..repeat(reverse: true);

    _confettiController = ConfettiController(duration: 2.seconds);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isDesktop = MediaQuery.of(context).size.width > 800;
  }

  @override
  void dispose() {
    gameState.removeListener(_onStateChanged);
    _pulseController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  void _onStateChanged() => setState(() {});

  void _openLevel(BuildContext context, int level) {
    Sfx.playPageTurn();
    Navigator.of(context)
        .push(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                ScrollScene(level: level),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
          ),
        )
        .then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return Stack(
      children: [
        // Background
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topLeft,
              radius: 1.5,
              colors: [Color(0xFFF7EBD3), Color(0xFFE8D5B5)],
            ),
          ),
        ),

        // Level markers
        // Map artwork + level markers (share the same points)
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final points =
                  _mapPoints(constraints, _isDesktop); // one source of truth
              final markerSize = _isDesktop ? 80.0 : 60.0;

              return Stack(
                children: [
                  // the path
                  CustomPaint(
                    painter: _AncientMapPainter(
                      points: points,
                      unlockedLevel: gameState.unlockedLevel,
                    ),
                  ),

                  // the markers
                  ...List.generate(points.length, (index) {
                    final level = index + 1;
                    final p = points[index];
                    final unlocked = gameState.unlockedLevel >= level;

                    return Positioned(
                      left: p.dx - markerSize / 2,
                      top: p.dy - markerSize / 2,
                      child: _LevelMarker(
                        level: level,
                        unlocked: unlocked,
                        pulseController: _pulseController,
                        size: markerSize,
                        onTap:
                            unlocked ? () => _openLevel(context, level) : null,
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ),


        // Confetti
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

        // Bottom action bar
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
    return Card(
      elevation: 8,
      color: Colors.white.withOpacity(0.9),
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
                    value: gameState.getCompletionPercentage(),
                    backgroundColor: Colors.grey[300],
                    color: const Color(0xFF8A6B3D),
                    minHeight: 8,
                  ),
                  const SizedBox(height: 4),
                  if(gameState.unlockedLevel <= 6)
                  Text(
                    'Chapters Complete: ${gameState.unlockedLevel-1} of 6',
                    style: TextStyle(
                      fontSize: _isDesktop ? 14 : 12,
                      color: Colors.grey,
                    ),
                  ),
                  if(gameState.unlockedLevel > 6)
                  Text(
                    'All chapters completed!',
                    style: TextStyle(
                      fontSize: _isDesktop ? 14 : 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            // SizedBox(width: _isDesktop ? 24 : 16),
            // FilledButton.icon(
            //   onPressed: () => setState(() => _confettiController.play()),
            //   icon: const Icon(Icons.celebration_outlined),
            //   label: Text(_isDesktop ? 'Celebrate Progress' : 'Celebrate'),
            //   style: FilledButton.styleFrom(
            //     backgroundColor: const Color(0xFF8A6B3D),
            //     padding: EdgeInsets.symmetric(
            //       horizontal: _isDesktop ? 20 : 16,
            //       vertical: _isDesktop ? 16 : 12,
            //     ),
            //   ),
            // ),
          ],
        ),
      ),
    );
  }
}

class _LevelMarker extends StatelessWidget {
  final int level;
  final bool unlocked;
  final AnimationController pulseController;
  final double size;
  final VoidCallback? onTap;

  const _LevelMarker({
    required this.level,
    required this.unlocked,
    required this.pulseController,
    required this.size,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final icon = _getLevelIcon(level);
    final color = unlocked ? _getLevelColor(level) : Colors.grey;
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
                color: color.withOpacity(0.4),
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
                      parent: pulseController, curve: Curves.easeInOut),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withOpacity(0.1),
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

  IconData _getLevelIcon(int level) {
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

  Color _getLevelColor(int level) {
    final colors = [
      Colors.blue.shade700,
      Colors.green.shade700,
      Colors.purple.shade700,
      Colors.orange.shade700,
      Colors.red.shade700,
      Colors.indigo.shade700,
    ];
    return colors[level - 1];
  }
}

class _AncientMapPainter extends CustomPainter {
  final List<Offset> points;
  final int unlockedLevel;

  _AncientMapPainter({required this.points, required this.unlockedLevel});

  @override
  void paint(Canvas canvas, Size size) {
    // parchment bg + border (unchanged)
    final bg = Paint()..color = const Color(0xFFF5F0E6);
    canvas.drawRect(Offset.zero & size, bg);
    final border = Paint()
      ..color = const Color(0xFF8A6B3D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawRect(
        Rect.fromLTWH(8, 8, size.width - 16, size.height - 16), border);

    if (points.length < 2) return;

    // smooth path through given points
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      path.quadraticBezierTo(p1.dx, p1.dy, p1.dx, p1.dy);
    }

    final pathPaint = Paint()
      ..color = const Color(0xFF8A6B3D).withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, pathPaint);

    // progress highlight
    final frac = ((unlockedLevel - 1) / (points.length - 1)).clamp(0.0, 1.0);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final m = metrics.first;
    final len = m.length * frac;
    final highlight = m.extractPath(0, len);
    final hiPaint = Paint()
      ..color = const Color(0xFF8A6B3D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawPath(highlight, hiPaint);

    // current position glow
    final t = m.getTangentForOffset(len)?.position;
    if (t != null) {
      final dot = Paint()..color = Colors.amber.shade700;
      canvas.drawCircle(t, 8, dot);
      final glow = Paint()..color = Colors.amber.withOpacity(0.3);
      canvas.drawCircle(t, 16, glow);
    }
  }

  @override
  bool shouldRepaint(covariant _AncientMapPainter old) =>
      old.points != points || old.unlockedLevel != unlockedLevel;
}


class ScrollScene extends StatefulWidget {
  final int level;
  const ScrollScene({super.key, required this.level});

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

  Map<String, dynamic> get _chapterData {
    final chapters = {
      1: {
        'title': 'Spiritual Blessings',
        'verse': 'Ephesians 1:3-14',
        'excerpt':
            'Blessed be the God and Father of our Lord Jesus Christ, who has blessed us in Christ with every spiritual blessing in the heavenly places, even as he chose us in him before the foundation of the world, that we should be holy and blameless before him.',
        'token': {
          'name': 'Divine Wisdom 📜',
          'description': 'Understanding of God\'s eternal plan'
        },
        'theme': Colors.blue,
      },
      2: {
        'title': 'Grace and Salvation',
        'verse': 'Ephesians 2:1-10',
        'excerpt':
            'For by grace you have been saved through faith. And this is not your own doing; it is the gift of God, not a result of works, so that no one may boast. For we are his workmanship, created in Christ Jesus for good works.',
        'token': {
          'name': 'Amazing Grace 🌿',
          'description': 'The gift of salvation through faith'
        },
        'theme': Colors.green,
      },
      3: {
        'title': 'Unity in Christ',
        'verse': 'Ephesians 2:11-22',
        'excerpt':
            'For he himself is our peace, who has made us both one and has broken down in his flesh the dividing wall of hostility. So then you are no longer strangers and aliens, but you are fellow citizens with the saints and members of the household of God.',
        'token': {
          'name': 'Sacred Unity ⚓',
          'description': 'Peace between Jews and Gentiles in Christ'
        },
        'theme': Colors.purple,
      },
      4: {
        'title': 'Walk Worthy',
        'verse': 'Ephesians 4:1-16',
        'excerpt':
            'I therefore, a prisoner for the Lord, urge you to walk in a manner worthy of the calling to which you have been called, with all humility and gentleness, with patience, bearing with one another in love, eager to maintain the unity of the Spirit in the bond of peace.',
        'token': {
          'name': 'Holy Calling 🕯',
          'description': 'Living worthy of our divine calling'
        },
        'theme': Colors.orange,
      },
      5: {
        'title': 'Imitators of God',
        'verse': 'Ephesians 5:1-21',
        'excerpt':
            'Therefore be imitators of God, as beloved children. And walk in love, as Christ loved us and gave himself up for us, a fragrant offering and sacrifice to God. For at one time you were darkness, but now you are light in the Lord. Walk as children of light.',
        'token': {
          'name': 'Divine Love ❤️',
          'description': 'Walking in love as Christ loved us'
        },
        'theme': Colors.red,
      },
      6: {
        'title': 'Armor of God',
        'verse': 'Ephesians 6:10-20',
        'excerpt':
            'Finally, be strong in the Lord and in the strength of his might. Put on the whole armor of God, that you may be able to stand against the schemes of the devil. Pray at all times in the Spirit, with all prayer and supplication.',
        'token': {
          'name': 'Spiritual Armor 🛡',
          'description': 'God\'s protection for spiritual warfare'
        },
        'theme': Colors.indigo,
      },
    };
    return chapters[widget.level] ?? chapters[1]!;
  }

  @override
  Widget build(BuildContext context) {
    if (_showQuiz) {
      return QuizScene(
        level: widget.level,
        onComplete: () => setState(() => _showQuiz = false),
      );
    }

    final data = _chapterData;
    final theme = data['theme'] as Color;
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
                // Scroll Container
                Container(
                  padding: EdgeInsets.all(_isDesktop ? 40 : 30),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDF7E3),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: const Color(0xFFE5D9C4), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.brown.withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Header
                      Row(
                        children: [
                          Icon(Icons.auto_stories,
                              color: theme, size: _isDesktop ? 40 : 32),
                          SizedBox(width: _isDesktop ? 16 : 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data['title'],
                                  style: GoogleFonts.cinzelDecorative(
                                    fontSize: _isDesktop ? 28 : 24,
                                    fontWeight: FontWeight.w700,
                                    color: theme,
                                  ),
                                ),
                                Text(
                                  data['verse'],
                                  style: TextStyle(
                                    fontSize: _isDesktop ? 18 : 16,
                                    color: theme.withOpacity(0.8),
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: _isDesktop ? 32 : 24),

                      // Excerpt
                      Container(
                        padding: EdgeInsets.all(_isDesktop ? 24 : 20),
                        decoration: BoxDecoration(
                          color: theme.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.withOpacity(0.2)),
                        ),
                        child: Text(
                          data['excerpt'],
                          style: TextStyle(
                            fontSize: fontSize,
                            height: 1.6,
                            color: Colors.black87,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(height: _isDesktop ? 32 : 24),

                      // Token Preview
                      Container(
                        padding: EdgeInsets.all(_isDesktop ? 20 : 16),
                        decoration: BoxDecoration(
                          color: theme.withOpacity(0.1),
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
                                    'Reward: ${data['token']['name']}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: theme,
                                      fontSize: _isDesktop ? 18 : 16,
                                    ),
                                  ),
                                  Text(
                                    data['token']['description'],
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

                // Action Buttons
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
                          SizedBox(width: 20),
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
                          SizedBox(height: 16),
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

class QuizScene extends StatefulWidget {
  final int level;
  final VoidCallback onComplete;
  const QuizScene({super.key, required this.level, required this.onComplete});

  @override
  State<QuizScene> createState() => _QuizSceneState();
}

class _QuizSceneState extends State<QuizScene>
    with SingleTickerProviderStateMixin {
  final GameState _gameState = GameState();
  late List<QuizQuestion> _questions;
  int _currentQuestionIndex = 0;
  int _score = 0;
  int? _selectedAnswer;
  bool _showResult = false;
  late AnimationController _animationController;
  late ConfettiController _confettiController;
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
    _questions = _getQuestionsForLevel(widget.level);
    _animationController = AnimationController(
      vsync: this,
      duration: 300.ms,
    );
    _confettiController = ConfettiController(duration: 2.seconds);
  }

  @override
  void dispose() {
    // Defer so any ConfettiWidget using it can dispose first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _confettiController.dispose();
    });
    super.dispose();
  }


  List<QuizQuestion> _getQuestionsForLevel(int level) {
    final questionBanks = {
      1: [
        QuizQuestion(
            'In Ephesians 1, what has God blessed us with in Christ?',
            [
              'Material wealth',
              'Every spiritual blessing',
              'Earthly power',
              'Long life'
            ],
            1,
            'Ephesians 1:3 says we are blessed with "every spiritual blessing in the heavenly places."'),
        QuizQuestion(
            'According to Ephesians 1:4, when were we chosen by God?',
            [
              'When we were born',
              'When we first believed',
              'Before the foundation of the world',
              'At the cross'
            ],
            2,
            'God chose us "before the foundation of the world, that we should be holy and blameless before him."'),
        QuizQuestion(
            'What is the purpose of God choosing us according to Ephesians 1:4?',
            [
              'To be wealthy',
              'To be famous',
              'To be holy and blameless',
              'To be powerful'
            ],
            2,
            'God chose us "that we should be holy and blameless before him."'),
      ],
      2: [
        QuizQuestion(
            'What were we dead in according to Ephesians 2:1?',
            ['Poverty', 'Trespasses and sins', 'Ignorance', 'Fear'],
            1,
            'We were "dead in the trespasses and sins in which you once walked."'),
        QuizQuestion(
            'How are we saved according to Ephesians 2:8?',
            [
              'By works',
              'By grace through faith',
              'By keeping the law',
              'By religious rituals'
            ],
            1,
            '"For by grace you have been saved through faith. And this is not your own doing; it is the gift of God."'),
        QuizQuestion(
            'What are we created for in Christ Jesus?',
            ['Comfort', 'Good works', 'Wealth', 'Fame'],
            1,
            '"For we are his workmanship, created in Christ Jesus for good works."'),
      ],
      3: [
        QuizQuestion(
            'What did Christ break down between Jews and Gentiles?',
            [
              'Cultural barriers',
              'The dividing wall of hostility',
              'Language differences',
              'Economic systems'
            ],
            1,
            'Christ "has broken down in his flesh the dividing wall of hostility" (Ephesians 2:14).'),
        QuizQuestion(
            'What are believers called in Ephesians 2:19?',
            [
              'Strangers and aliens',
              'Fellow citizens with the saints',
              'Outsiders',
              'Visitors'
            ],
            1,
            'You are "fellow citizens with the saints and members of the household of God."'),
        QuizQuestion(
            'What is being built together in Ephesians 2:22?',
            [
              'A new temple',
              'A dwelling place for God',
              'A holy city',
              'A spiritual kingdom'
            ],
            1,
            'In Christ, "you also are being built together into a dwelling place for God by the Spirit."'),
      ],
      4: [
        QuizQuestion(
            'How should we walk according to Ephesians 4:1?',
            [
              'In a manner worthy of our calling',
              'According to our feelings',
              'As the world walks',
              'Without purpose'
            ],
            0,
            '"Walk in a manner worthy of the calling to which you have been called."'),
        QuizQuestion(
            'What virtue is NOT listed in Ephesians 4:2?',
            ['Humility', 'Gentleness', 'Patience', 'Wealth'],
            3,
            'We are called to walk "with all humility and gentleness, with patience, bearing with one another in love."'),
        QuizQuestion(
            'How many "ones" are listed in Ephesians 4:4-6?',
            ['Five', 'Six', 'Seven', 'Eight'],
            2,
            'There is one body, one Spirit, one hope, one Lord, one faith, one baptism, one God and Father of all.'),
      ],
      5: [
        QuizQuestion(
            'What are we called to be in Ephesians 5:1?',
            [
              'Imitators of God',
              'Followers of traditions',
              'Observers of rituals',
              'Keepers of laws'
            ],
            0,
            '"Therefore be imitators of God, as beloved children."'),
        QuizQuestion(
            'How should we walk according to Ephesians 5:2?',
            ['In love', 'In fear', 'In doubt', 'In pride'],
            0,
            '"And walk in love, as Christ loved us and gave himself up for us."'),
        QuizQuestion(
            'What should characterize our speech according to Ephesians 5:4?',
            ['Thanksgiving', 'Complaining', 'Gossip', 'Coarse joking'],
            0,
            '"Let there be no filthiness nor foolish talk nor crude joking, which are out of place, but instead let there be thanksgiving."'),
      ],
      6: [
        QuizQuestion(
            'Where do we get strength according to Ephesians 6:10?',
            ['In the Lord', 'In ourselves', 'In others', 'In wealth'],
            0,
            '"Be strong in the Lord and in the strength of his might."'),
        QuizQuestion(
            'What is our struggle against according to Ephesians 6:12?',
            [
              'Flesh and blood',
              'Spiritual forces',
              'Economic systems',
              'Political powers'
            ],
            1,
            '"For we do not wrestle against flesh and blood, but against the rulers, against the authorities, against the cosmic powers over this present darkness."'),
        QuizQuestion(
            'What is the sword of the Spirit?',
            ['The word of God', 'Prayer', 'Faith', 'Righteousness'],
            0,
            '"Take the sword of the Spirit, which is the word of God."'),
      ],
    };
    return questionBanks[level] ?? questionBanks[1]!;
  }

  void _selectAnswer(int index) {
    if (_showResult) return;

    setState(() {
      _selectedAnswer = index;
      _showResult = true;
    });

    _animationController.forward(from: 0.0);

    final isCorrect = index == _questions[_currentQuestionIndex].correctIndex;
    if (isCorrect) {
      _score++;
      Sfx.playCorrect();
    }

    Future.delayed(2.seconds, () {
      if (_currentQuestionIndex < _questions.length - 1) {
        setState(() {
          _currentQuestionIndex++;
          _selectedAnswer = null;
          _showResult = false;
        });
      } else {
        _completeQuiz();
      }
    });
  }

  Future<void> _completeQuiz() async {
    final percentage = (_score / _questions.length * 100).round();
    await _gameState.updateScore(widget.level, percentage);

    final passed = percentage >= 70;
    if (passed) {
      final tokenData = _getTokenForLevel(widget.level);
      await _gameState.awardToken(
        'Chapter ${widget.level}',
        tokenData['name']!,
        tokenData['description']!,
      );
      await _gameState.unlockNext();
      Sfx.playUnlock();
    }

    if (!mounted) return;

    // Create a local controller that lives for the dialog only
    final confetti = ConfettiController(duration: 2.seconds)..play();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => QuizCompleteDialog(
        score: _score,
        total: _questions.length,
        level: widget.level,
        earnedToken: passed ? _getTokenForLevel(widget.level) : null,
        confettiController: confetti,
        onClose: () {
          Navigator.of(context).pop();
          widget.onComplete();
        },
      ),
    );

    // Dispose AFTER the dialog is fully closed
    confetti.dispose();
  }


  Map<String, String> _getTokenForLevel(int level) {
    final tokens = {
      1: {
        'name': 'Divine Wisdom 📜',
        'description': 'Understanding of God\'s eternal plan'
      },
      2: {
        'name': 'Amazing Grace 🌿',
        'description': 'The gift of salvation through faith'
      },
      3: {
        'name': 'Sacred Unity ⚓',
        'description': 'Peace between Jews and Gentiles in Christ'
      },
      4: {
        'name': 'Holy Calling 🕯',
        'description': 'Living worthy of our divine calling'
      },
      5: {
        'name': 'Divine Love ❤️',
        'description': 'Walking in love as Christ loved us'
      },
      6: {
        'name': 'Spiritual Armor 🛡',
        'description': 'God\'s protection for spiritual warfare'
      },
    };
    return tokens[level] ?? tokens[1]!;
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
                // Question Header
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

                // Answers
                Expanded(
                  child: ListView.builder(
                    itemCount: question.answers.length,
                    itemBuilder: (context, index) {
                      final isSelected = _selectedAnswer == index;
                      final isCorrect = index == question.correctIndex;

                      Color? backgroundColor;
                      if (_showResult) {
                        if (isCorrect) {
                          backgroundColor = Colors.green.withOpacity(0.1);
                        } else if (isSelected && !isCorrect) {
                          backgroundColor = Colors.red.withOpacity(0.1);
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
                                      color:
                                          isCorrect ? Colors.green : Colors.red,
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

                // Explanation (if shown)
                if (_showResult) ...[
                  SizedBox(height: _isDesktop ? 24 : 16),
                  Card(
                    color: Colors.blue.withOpacity(0.05),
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

class QuizQuestion {
  final String question;
  final List<String> answers;
  final int correctIndex;
  final String explanation;

  QuizQuestion(
      this.question, this.answers, this.correctIndex, this.explanation);
}

class QuizCompleteDialog extends StatelessWidget {
  final int score;
  final int total;
  final int level;
  final Map<String, String>? earnedToken;
  final ConfettiController confettiController;
  final VoidCallback onClose;

  const QuizCompleteDialog({
    super.key,
    required this.score,
    required this.total,
    required this.level,
    this.earnedToken,
    required this.confettiController,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (score / total * 100).round();
    final passed = percentage >= 70;
    final isDesktop = MediaQuery.of(context).size.width > 600;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Stack(
        children: [
          // Confetti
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

          // Content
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
                        color: Colors.amber.withOpacity(0.1),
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
                                  'Earned: ${earnedToken!['name']}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: isDesktop ? 18 : 16,
                                  ),
                                ),
                                Text(
                                  earnedToken!['description']!,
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

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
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

  @override
  Widget build(BuildContext context) {
    final tokens = _gameState.tokens.entries.toList();
    final totalScore = _gameState.getTotalScore();
    final crossAxisCount = _isDesktop ? 3 : 2;
    // Rewards grid
    final childAspectRatio =
        _isDesktop ? 1.1 : 0.9; // was 1.2 → tighter; 0.9 → taller cells


    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: _isDesktop ? 250 : 200,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                'Your Rewards',
                style: GoogleFonts.cinzelDecorative(
                  fontWeight: FontWeight.w600,
                ),
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF8A6B3D), Color(0xFF6B4F2D)],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 20,
                      right: 20,
                      child: Icon(Icons.workspace_premium,
                          size: _isDesktop ? 80 : 60,
                          color: Colors.amber.withOpacity(0.3)),
                    ),
                    Positioned(
                      bottom: 20,
                      left: 20,
                      child: Icon(Icons.auto_stories,
                          size: _isDesktop ? 50 : 40,
                          color: Colors.amber.withOpacity(0.3)),
                    ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$totalScore',
                            style: TextStyle(
                              fontSize: _isDesktop ? 64 : 48,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Total Score',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: _isDesktop ? 20 : 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.all(_isDesktop ? 24 : 16),
            sliver: tokens.isEmpty
                ? SliverToBoxAdapter(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(_isDesktop ? 60 : 40),
                        child: Column(
                          children: [
                            Icon(Icons.workspace_premium_outlined,
                                size: _isDesktop ? 80 : 64,
                                color: Colors.grey[400]),
                            SizedBox(height: _isDesktop ? 24 : 16),
                            Text(
                              'No tokens yet!',
                              style: TextStyle(
                                fontSize: _isDesktop ? 24 : 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: _isDesktop ? 12 : 8),
                            Text(
                              'Complete chapter quizzes to earn virtue tokens.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: _isDesktop ? 18 : 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: _isDesktop ? 20 : 16,
                      mainAxisSpacing: _isDesktop ? 20 : 16,
                      childAspectRatio: childAspectRatio,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final token = tokens[index];
                        return _TokenCard(
                          name: token.key,
                          description: token.value,
                          isDesktop: _isDesktop,
                        );
                      },
                      childCount: tokens.length,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _TokenCard extends StatelessWidget {
  final String name;
  final String description;
  final bool isDesktop;

  const _TokenCard({
    required this.name,
    required this.description,
    required this.isDesktop,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.amber.shade50, Colors.orange.shade50],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: EdgeInsets.all(isDesktop ? 20 : 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.workspace_premium,
                  size: isDesktop ? 40 : 32, color: Colors.amber.shade700),
              SizedBox(height: isDesktop ? 16 : 12),
              Text(
                name,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: isDesktop ? 18 : 16,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: isDesktop ? 12 : 8),
              Text(
                description,
                style: TextStyle(
                  fontSize: isDesktop ? 14 : 12,
                  color: Colors.black54,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
                  return _ChapterCard(level: level, isDesktop: isDesktop);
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

class _ChapterCard extends StatelessWidget {
  final int level;
  final bool isDesktop;

  const _ChapterCard({required this.level, required this.isDesktop});

  @override
  Widget build(BuildContext context) {
    final titles = [
      'Spiritual Blessings',
      'Grace & Salvation',
      'Unity in Christ',
      'Walk Worthy',
      'Imitate God',
      'Armor of God'
    ];

    final verses = [
      'Ephesians 1:3-14',
      'Ephesians 2:1-10',
      'Ephesians 2:11-22',
      'Ephesians 4:1-16',
      'Ephesians 5:1-21',
      'Ephesians 6:10-20'
    ];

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
                _getChapterColor(level).withOpacity(0.1),
                _getChapterColor(level).withOpacity(0.05),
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
                    color: _getChapterColor(level).withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getChapterIcon(level),
                    color: _getChapterColor(level),
                    size: isDesktop ? 28 : 24,
                  ),
                ),
                SizedBox(height: isDesktop ? 16 : 12),
                Text(
                  'Chapter $level',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _getChapterColor(level),
                    fontSize: isDesktop ? 16 : 14,
                  ),
                ),
                SizedBox(height: isDesktop ? 8 : 4),
                Text(
                  titles[level - 1],
                  style: TextStyle(
                    fontSize: isDesktop ? 14 : 12,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: isDesktop ? 8 : 4),
                Text(
                  verses[level - 1],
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

  Color _getChapterColor(int level) {
    final colors = [
      Colors.blue.shade700,
      Colors.green.shade700,
      Colors.purple.shade700,
      Colors.orange.shade700,
      Colors.red.shade700,
      Colors.indigo.shade700,
    ];
    return colors[level - 1];
  }

  IconData _getChapterIcon(int level) {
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

class ChapterStudyScreen extends StatelessWidget {
  final int level;

  const ChapterStudyScreen({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 600;
    final content = _getChapterContent(level);

    return Scaffold(
      appBar: AppBar(
        title: Text('Chapter $level Study'),
        backgroundColor: _getChapterColor(level),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(isDesktop ? 24 : 16),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isDesktop ? 900 : 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(isDesktop ? 30 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          content['title']!,
                          style: TextStyle(
                            fontSize: isDesktop ? 28 : 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: isDesktop ? 12 : 8),
                        Text(
                          content['verse']!,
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

                // Scripture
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
                          content['scripture']!,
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

                // Key Themes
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
                        ...content['themes']!.map((theme) => Padding(
                              padding: EdgeInsets.symmetric(
                                  vertical: isDesktop ? 6 : 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.arrow_forward_ios,
                                      size: isDesktop ? 18 : 16,
                                      color: Colors.grey),
                                  SizedBox(width: isDesktop ? 12 : 8),
                                  Expanded(
                                    child: Text(
                                      theme,
                                      style: TextStyle(
                                          fontSize: isDesktop ? 16 : 14),
                                    ),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: isDesktop ? 24 : 20),

                // Application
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
                          content['application']!,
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

  Map<String, dynamic> _getChapterContent(int level) {
    final contents = {
      1: {
        'title': 'Spiritual Blessings in Christ',
        'verse': 'Ephesians 1:3-14',
        'scripture':
            'Blessed be the God and Father of our Lord Jesus Christ, who has blessed us in Christ with every spiritual blessing in the heavenly places, even as he chose us in him before the foundation of the world, that we should be holy and blameless before him. In love he predestined us for adoption to himself as sons through Jesus Christ, according to the purpose of his will, to the praise of his glorious grace, with which he has blessed us in the Beloved.',
        'themes': [
          'God\'s eternal election and predestination',
          'Spiritual blessings in heavenly realms',
          'Adoption as God\'s children through Christ',
          'Redemption and forgiveness through his blood',
          'The mystery of God\'s will revealed'
        ],
        'application':
            'Reflect on the incredible spiritual blessings you have in Christ. Remember that your salvation is part of God\'s eternal plan, chosen before creation. Live today with the confidence that you are adopted, redeemed, and sealed by the Holy Spirit.'
      },
      2: {
        'title': 'Grace and Salvation',
        'verse': 'Ephesians 2:1-10',
        'scripture':
            'And you were dead in the trespasses and sins in which you once walked, following the course of this world, following the prince of the power of the air, the spirit that is now at work in the sons of disobedience. But God, being rich in mercy, because of the great love with which he loved us, even when we were dead in our trespasses, made us alive together with Christ—by grace you have been saved.',
        'themes': [
          'Spiritual death and separation from God',
          'God\'s rich mercy and great love',
          'Salvation by grace through faith',
          'Created for good works in Christ',
          'The gift of God, not of works'
        ],
        'application':
            'Remember that your salvation is entirely God\'s work. You were spiritually dead, but God made you alive in Christ. Walk in the good works God prepared for you, not to earn salvation, but as a response to His amazing grace.'
      },
      3: {
        'title': 'Unity in Christ',
        'verse': 'Ephesians 2:11-22',
        'scripture':
            'For he himself is our peace, who has made us both one and has broken down in his flesh the dividing wall of hostility by abolishing the law of commandments expressed in ordinances, that he might create in himself one new man in place of the two, so making peace, and might reconcile us both to God in one body through the cross, thereby killing the hostility.',
        'themes': [
          'Christ as our peace and unifier',
          'Breaking down walls of hostility',
          'One new humanity in Christ',
          'Reconciliation to God and each other',
          'The household of God built together'
        ],
        'application':
            'Embrace the unity we have in Christ across all human divisions. Actively work to maintain the unity of the Spirit in your relationships and church community. Remember that in Christ, we are all one family.'
      },
      4: {
        'title': 'Walk Worthy of Your Calling',
        'verse': 'Ephesians 4:1-16',
        'scripture':
            'I therefore, a prisoner for the Lord, urge you to walk in a manner worthy of the calling to which you have been called, with all humility and gentleness, with patience, bearing with one another in love, eager to maintain the unity of the Spirit in the bond of peace.',
        'themes': [
          'Walking worthy of our calling',
          'Virtues for Christian living',
          'Maintaining spiritual unity',
          'Diversity of spiritual gifts',
          'Growing into maturity in Christ'
        ],
        'application':
            'Examine your daily life to ensure it reflects your high calling in Christ. Practice humility, gentleness, and patience in relationships. Use your spiritual gifts to build up the body of Christ and help others grow to maturity.'
      },
      5: {
        'title': 'Imitators of God',
        'verse': 'Ephesians 5:1-21',
        'scripture':
            'Therefore be imitators of God, as beloved children. And walk in love, as Christ loved us and gave himself up for us, a fragrant offering and sacrifice to God. For at one time you were darkness, but now you are light in the Lord. Walk as children of light.',
        'themes': [
          'Imitating God as His children',
          'Walking in love as Christ loved',
          'Living as children of light',
          'Being filled with the Spirit',
          'Thankfulness and worship'
        ],
        'application':
            'As God\'s beloved children, imitate His character in your daily life. Let Christ\'s sacrificial love be your model for how to treat others. Walk in the light by rejecting darkness and letting your life shine with truth and goodness.'
      },
      6: {
        'title': 'The Armor of God',
        'verse': 'Ephesians 6:10-20',
        'scripture':
            'Finally, be strong in the Lord and in the strength of his might. Put on the whole armor of God, that you may be able to stand against the schemes of the devil. For we do not wrestle against flesh and blood, but against the rulers, against the authorities, against the cosmic powers over this present darkness, against the spiritual forces of evil in the heavenly places.',
        'themes': [
          'Strength in the Lord\'s might',
          'The whole armor of God',
          'Spiritual warfare reality',
          'Standing firm against evil',
          'Prayer as essential weapon'
        ],
        'application':
            'Recognize the spiritual nature of your struggles and depend on God\'s strength, not your own. Daily put on each piece of the spiritual armor through prayer and obedience. Stay alert in prayer for yourself and all believers.'
      },
    };
    return contents[level] ?? contents[1]!;
  }

  Color _getChapterColor(int level) {
    final colors = [
      Colors.blue.shade700,
      Colors.green.shade700,
      Colors.purple.shade700,
      Colors.orange.shade700,
      Colors.red.shade700,
      Colors.indigo.shade700,
    ];
    return colors[level - 1];
  }
}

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
            'Are you sure you want to reset all your progress? This cannot be undone.'),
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
                // Stats Cards
                _isDesktop
                    ? Row(
                        children: [
                          Expanded(
                              child: _StatCard(
                            title: 'Chapters Completed',
                            value: '${_gameState.unlockedLevel - 1}/6',
                            icon: Icons.auto_stories,
                            color: Colors.blue,
                            isDesktop: _isDesktop,
                          )),
                          SizedBox(width: 16),
                          Expanded(
                              child: _StatCard(
                            title: 'Virtue Tokens',
                            value: '$tokensCount',
                            icon: Icons.workspace_premium,
                            color: Colors.amber,
                            isDesktop: _isDesktop,
                          )),
                          SizedBox(width: 16),
                          Expanded(
                              child: _StatCard(
                            title: 'Total Score',
                            value: '$totalScore',
                            icon: Icons.leaderboard,
                            color: Colors.green,
                            isDesktop: _isDesktop,
                          )),
                          const SizedBox(width: 16),
                          Expanded(
                              child: _StatCard(
                            title: 'Completion',
                            value: '${(completion * 100).round()}%',
                            icon: Icons.flag,
                            color: Colors.purple,
                            isDesktop: _isDesktop,
                          )),
                        ],
                      )
                    : Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                  child: _StatCard(
                                title: 'Chapters Completed',
                                value: '${_gameState.unlockedLevel - 1}/6',
                                icon: Icons.auto_stories,
                                color: Colors.blue,
                                isDesktop: _isDesktop,
                              )),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: _StatCard(
                                title: 'Virtue Tokens',
                                value: '$tokensCount',
                                icon: Icons.workspace_premium,
                                color: Colors.amber,
                                isDesktop: _isDesktop,
                              )),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                  child: _StatCard(
                                title: 'Total Score',
                                value: '$totalScore',
                                icon: Icons.leaderboard,
                                color: Colors.green,
                                isDesktop: _isDesktop,
                              )),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: _StatCard(
                                title: 'Completion',
                                value: '${(completion * 100).round()}%',
                                icon: Icons.flag,
                                color: Colors.purple,
                                isDesktop: _isDesktop,
                              )),
                            ],
                          ),
                        ],
                      ),

                SizedBox(height: _isDesktop ? 32 : 24),

                // Progress by Chapter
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

                  return Card(
                    margin: EdgeInsets.only(bottom: _isDesktop ? 16 : 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            completed ? _getChapterColor(chapter) : Colors.grey,
                        child: Text(
                          '$chapter',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(
                        'Chapter $chapter',
                        style: TextStyle(fontSize: _isDesktop ? 18 : 16),
                      ),
                      subtitle: LinearProgressIndicator(
                        value: score / 100,
                        backgroundColor: Colors.grey[200],
                        color: _getChapterColor(chapter),
                      ),
                      trailing: Text(
                        '$score%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: _isDesktop ? 16 : 14,
                          color: _getChapterColor(chapter),
                        ),
                      ),
                    ),
                  );
                }),

                SizedBox(height: _isDesktop ? 32 : 24),

                // Reset Progress
                Card(
                  color: Colors.red.withOpacity(0.05),
                  child: ListTile(
                    leading: Icon(Icons.restart_alt,
                        color: Colors.red, size: _isDesktop ? 32 : 24),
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

  Color _getChapterColor(int level) {
    final colors = [
      Colors.blue.shade700,
      Colors.green.shade700,
      Colors.purple.shade700,
      Colors.orange.shade700,
      Colors.red.shade700,
      Colors.indigo.shade700,
    ];
    return colors[level - 1];
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDesktop;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.isDesktop,
  });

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
