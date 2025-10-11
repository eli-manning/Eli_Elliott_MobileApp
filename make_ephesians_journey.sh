#!/usr/bin/env bash
set -euo pipefail

APP_NAME="Journey Through Ephesians"
PKG_NAME="ephesians_journey"
ORG_ID="com.elimanning"

# Ensure Flutter exists
command -v flutter >/dev/null 2>&1 || { echo "❌ Flutter not found. Install Flutter first."; exit 1; }

rm -rf "$PKG_NAME"
mkdir -p "$PKG_NAME"
pushd "$PKG_NAME" >/dev/null

flutter create --project-name "${PKG_NAME//-/_}" --org "$ORG_ID" .
flutter config --enable-web

cat > pubspec.yaml <<'YAML'
name: ephesians_journey
description: A game-like, cartoon parchment journey through Ephesians (web-first, no APIs).
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.3.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  shared_preferences: ^2.3.2
  google_fonts: ^6.2.1
  flutter_markdown: ^0.7.7+1
  just_audio: ^0.9.42
  flutter_animate: ^4.5.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0

flutter:
  uses-material-design: true
  assets:
    - assets/credits.md
YAML

mkdir -p assets
cat > assets/credits.md <<'EOF'
**Credits (placeholders)**
- Ambient & SFX: CC0/royalty-free demo clips via freesound.org and pixabay.com (network streamed).
- Map artwork placeholder: stylized in-app drawing; replace with your own PNG/SVG if desired.
EOF

mkdir -p lib/scenes
cat > lib/main.dart <<'DART'
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle, SystemUiOverlayStyle;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:just_audio/just_audio.dart';

void main() { runApp(const JourneyApp()); }

class JourneyApp extends StatelessWidget {
  const JourneyApp({super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF8A6B3D), brightness: Brightness.light);
    return MaterialApp(
      title: 'Journey Through Ephesians',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F0E6),
        textTheme: GoogleFonts.gentiumBookBasicTextTheme(),
      ),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget { const Shell({super.key}); @override State<Shell> createState() => _ShellState(); }
class _ShellState extends State<Shell> {
  int _index = 0;
  final _pages = const [ MapHub(), InventoryScreen(), ReaderScreen(), AboutScreen() ];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Journey Through Ephesians', style: GoogleFonts.cinzelDecorative(fontWeight: FontWeight.w900, letterSpacing: 1.0)),
        backgroundColor: const Color(0xFF8A6B3D), foregroundColor: Colors.white, systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index, onDestinationSelected: (i)=>setState(()=>_index=i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Map'),
          NavigationDestination(icon: Icon(Icons.workspace_premium_outlined), label: 'Inventory'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'Reader'),
          NavigationDestination(icon: Icon(Icons.info_outline), label: 'About'),
        ],
      ),
    );
  }
}

class GameState extends ChangeNotifier {
  static const _kUnlockedKey = 'ej_unlocked_level';
  static const _kTokensKey = 'ej_tokens';
  int unlockedLevel = 1;
  final Set<String> tokens = {};
  static final GameState _instance = GameState._internal();
  GameState._internal();
  factory GameState() => _instance;
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    unlockedLevel = p.getInt(_kUnlockedKey) ?? 1;
    tokens..clear()..addAll((p.getStringList(_kTokensKey) ?? const []));
    notifyListeners();
  }
  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kUnlockedKey, unlockedLevel);
    await p.setStringList(_kTokensKey, tokens.toList());
  }
  Future<void> unlockNext() async { if (unlockedLevel < 6){ unlockedLevel += 1; await save(); notifyListeners(); } }
  Future<void> award(String token) async { tokens.add(token); await save(); notifyListeners(); }
}

class Sfx {
  static AudioPlayer? _ambient;
  static Future<void> playAmbient() async {
    _ambient ??= AudioPlayer();
    await _ambient!.setUrl('https://cdn.pixabay.com/download/audio/2021/10/26/audio_f36b3e0aa0.mp3?filename=soft-ambience-ambient-10692.mp3');
    _ambient!.setVolume(0.25); _ambient!.setLoopMode(LoopMode.one); _ambient!.play();
  }
  static Future<void> stopAmbient() async { await _ambient?.stop(); }
  static Future<void> correct() async { final p = AudioPlayer(); await p.setUrl('https://cdn.pixabay.com/download/audio/2021/09/06/audio_7a79e2c77a.mp3?filename=correct-2-46134.mp3'); await p.play(); await p.dispose(); }
  static Future<void> stamp() async { final p = AudioPlayer(); await p.setUrl('https://cdn.pixabay.com/download/audio/2022/03/24/audio_0edf8b14bd.mp3?filename=stamp-1-88779.mp3'); await p.play(); await p.dispose(); }
}

class MapHub extends StatefulWidget { const MapHub({super.key}); @override State<MapHub> createState() => _MapHubState(); }
class _MapHubState extends State<MapHub> {
  final gs = GameState();
  @override void initState(){ super.initState(); gs.addListener(_onState); gs.load(); Sfx.playAmbient(); }
  @override void dispose(){ gs.removeListener(_onState); super.dispose(); }
  void _onState()=>setState((){});
  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _MapPainter()).animate().fadeIn(duration: 600.ms)),
      Positioned.fill(child: Center(child: Wrap(spacing: 18, runSpacing: 18, children: List.generate(6,(i){
        final level=i+1; final unlocked=gs.unlockedLevel>=level;
        return _LevelMarker(level: level, unlocked: unlocked, onTap: unlocked?()=>_openLevel(context, level):null);
      })))),
      Positioned(right:16,bottom:16,child: FilledButton.icon(onPressed: ()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const InventoryScreen())), icon: const Icon(Icons.workspace_premium_outlined), label: const Text('Inventory'))),
    ]);
  }
  void _openLevel(BuildContext context,int level){ Navigator.of(context).push(MaterialPageRoute(builder:(_)=>ScrollScene(level: level))); }
}

class _LevelMarker extends StatelessWidget {
  final int level; final bool unlocked; final VoidCallback? onTap;
  const _LevelMarker({required this.level, required this.unlocked, this.onTap});
  @override
  Widget build(BuildContext context) {
    final color = unlocked ? Colors.amber.shade700 : Colors.grey.shade400;
    final glow = unlocked ? Colors.amberAccent : Colors.transparent;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: 250.ms,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFDF7E3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color, width: 2),
          boxShadow: [BoxShadow(color: glow, blurRadius: unlocked ? 14 : 0)],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.location_on, color: color, size: 28), const SizedBox(height: 6),
          Text('Chapter $level', style: TextStyle(fontWeight: FontWeight.w800, color: color)),
        ]),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..shader = const LinearGradient(colors:[Color(0xFFF7EBD3),Color(0xFFF0E0B6)], begin: Alignment.topLeft, end: Alignment.bottomRight).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);
    final edge = Paint()..color = const Color(0xFFE3CE9B);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(16,16,size.width-32,size.height-32), const Radius.circular(24)), edge);
    final route = Path()
      ..moveTo(size.width*0.2, size.height*0.7)
      ..quadraticBezierTo(size.width*0.35, size.height*0.5, size.width*0.5, size.height*0.6)
      ..quadraticBezierTo(size.width*0.7, size.height*0.75, size.width*0.82, size.height*0.4);
    final routePaint = Paint()..color=const Color(0xFF8A6B3D)..strokeWidth=3..style=PaintingStyle.stroke;
    canvas.drawPath(route, routePaint);
    final center = Offset(size.width-60, 60);
    final rose = Paint()..color = const Color(0xFF8A6B3D);
    for (int i=0;i<4;i++){
      final angle = i*pi/2; final p = Path();
      p.moveTo(center.dx, center.dy);
      p.lineTo(center.dx+22*cos(angle), center.dy+22*sin(angle));
      p.lineTo(center.dx+6*cos(angle+pi/8), center.dy+6*sin(angle+pi/8));
      p.close(); canvas.drawPath(p, rose);
    }
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}

class ScrollScene extends StatelessWidget {
  final int level; const ScrollScene({super.key, required this.level});
  String get _excerpt {
    switch (level) {
      case 1: return '“Blessed be the God and Father… to unite all things in Christ.” (Eph 1:3–10)';
      case 2: return '“By grace you have been saved through faith… created for good works.” (Eph 2:4–10)';
      case 3: return '“He himself is our peace… one new humanity.” (Eph 2:14–22)';
      case 4: return '“Walk in a manner worthy… one body, one Spirit, one hope.” (Eph 4:1–6)';
      case 5: return '“Be imitators of God… walk in love, as Christ loved us.” (Eph 5:1–2)';
      default: return '“Be strong in the Lord… put on the whole armor of God.” (Eph 6:10–18)';
    }
  }
  String get _token {
    switch (level) { case 1: return 'Wisdom 📜'; case 2: return 'Grace 🌿'; case 3: return 'Unity ⚓'; case 4: return 'Calling 🕯'; case 5: return 'Love ❤️'; default: return 'Armor 🛡'; }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Chapter $level — Scroll')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Container(
            margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFDF7E3), borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE5D9C4)), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0,8))],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Scroll Fragment', style: GoogleFonts.cinzelDecorative(fontSize: 24, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(_excerpt, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, height: 1.4)),
              const SizedBox(height: 16),
              Text('Complete the reflection to earn: $_token'),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () { Navigator.of(context).push(MaterialPageRoute(builder: (_)=>QuizScene(level: level))); },
                icon: const Icon(Icons.quiz_outlined), label: const Text('Begin Reflection Quiz'),
              ),
            ]),
          ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.98,0.98), end: const Offset(1,1)),
        ),
      ),
    );
  }
}

class QuizScene extends StatefulWidget { final int level; const QuizScene({super.key, required this.level}); @override State<QuizScene> createState()=>_QuizSceneState(); }
class _QuizSceneState extends State<QuizScene> {
  int score=0; int qIndex=0; late final List<_Q> qs;
  @override void initState(){ super.initState(); qs=_quizFor(widget.level); }
  List<_Q> _quizFor(int level){
    switch (level) {
      case 1: return [ _Q('In Ephesians 1, God’s plan is to unite all things in whom?', ['Moses','Paul','Christ','Angels'], 2), _Q('Paul blesses God for every ___ blessing in Christ.', ['material','spiritual','seasonal','temporal'], 1), ];
      case 2: return [ _Q('Salvation is by ___ through faith (2:8).', ['works','law','grace','ritual'], 2), _Q('Believers are created for ___ (2:10).', ['comfort','good works','solitude','debate'], 1), ];
      case 3: return [ _Q('Christ is our ___ who made Jews and Gentiles one (2:14).', ['judge','peace','teacher','example'], 1), _Q('Believers become fellow citizens and members of God’s ___.', ['army','household','academy','guild'], 1), ];
      case 4: return [ _Q('Walk in a manner ___ of the calling (4:1).', ['afraid','worthy','independent','hidden'], 1), _Q('There is one body, one Spirit, one ___ (4:4).', ['culture','leader','hope','vision'], 2), ];
      case 5: return [ _Q('Be ___ of God and walk in love (5:1).', ['critics','imitators','spectators','leaders'], 1), _Q('Christ loved us and gave himself up as a fragrant ___.', ['argument','offering','parable','vision'], 1), ];
      default: return [ _Q('Be strong in the Lord and put on the whole armor of ___.', ['Israel','God','Rome','Angels'], 1), _Q('Take the sword of the Spirit, which is the ___.', ['tradition','word of God','vision','song'], 1), _Q('Pray at ___ times in the Spirit (6:18).', ['few','set','all','rare'], 2), ];
    }
  }
  void _answer(int choice) async {
    final correct = qs[qIndex].answerIndex==choice;
    if (correct){ score++; await Sfx.correct(); }
    if (qIndex < qs.length-1){ setState(()=>qIndex++);} else { await _finish(); }
  }
  Future<void> _finish() async {
    final gs=GameState(); await gs.load();
    final token = switch (widget.level){ case 1=>'Wisdom 📜'; case 2=>'Grace 🌿'; case 3=>'Unity ⚓'; case 4=>'Calling 🕯'; case 5=>'Love ❤️'; default=>'Armor 🛡'; };
    await gs.award(token); await gs.unlockNext(); await Sfx.stamp();
    if (!mounted) return;
    showDialog(context: context, builder: (_)=>AlertDialog(title: const Text('Chapter Complete!'), content: Text('Score: $score / ${qs.length}\nYou earned: $token'), actions: [TextButton(onPressed: ()=>Navigator.pop(context), child: const Text('OK'))],)).then((_){
      Navigator.of(context).popUntil((r)=>r.isFirst);
    });
  }
  @override
  Widget build(BuildContext context) {
    final q=qs[qIndex];
    return Scaffold(
      appBar: AppBar(title: Text('Reflection — Q${qIndex+1}/${qs.length}')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(q.prompt, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                for (int i=0;i<q.choices.length;i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      tileColor: const Color(0xFFF8F1DF),
                      title: Text(q.choices[i]),
                      onTap: ()=>_answer(i),
                    ),
                  ),
              ]),
            ),
          ).animate().fadeIn(duration: 300.ms).slide(begin: const Offset(0,.05), end: Offset.zero),
        ),
      ),
    );
  }
}
class _Q { final String prompt; final List<String> choices; final int answerIndex; _Q(this.prompt,this.choices,this.answerIndex); }

class InventoryScreen extends StatefulWidget { const InventoryScreen({super.key}); @override State<InventoryScreen> createState()=>_InventoryScreenState(); }
class _InventoryScreenState extends State<InventoryScreen> {
  final gs=GameState();
  @override void initState(){ super.initState(); gs.addListener(_on); gs.load(); }
  @override void dispose(){ gs.removeListener(_on); super.dispose(); }
  void _on()=>setState((){});
  @override
  Widget build(BuildContext context) {
    final tokens = gs.tokens.toList()..sort();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Virtue Tokens', style: GoogleFonts.cinzelDecorative(fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      if (tokens.isEmpty) const Text('No tokens yet. Complete a chapter to earn one.')
      else Wrap(spacing:12, runSpacing:12, children: tokens.map((t)=>Chip(label: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: const Color(0xFFFDF7E3), side: const BorderSide(color: Color(0xFFE5D9C4)),)).toList()),
      const SizedBox(height: 24),
      Text('Progress', style: GoogleFonts.cinzelDecorative(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      LinearProgressIndicator(value: (gs.unlockedLevel-1)/5, minHeight: 10, backgroundColor: const Color(0xFFEADFC8)),
      const SizedBox(height: 12),
      Text('Unlocked up to Chapter ${gs.unlockedLevel} of 6'),
    ]);
  }
}

class ReaderScreen extends StatefulWidget { const ReaderScreen({super.key}); @override State<ReaderScreen> createState()=>_ReaderScreenState(); }
class _ReaderScreenState extends State<ReaderScreen> {
  String _credits='';
  @override void initState(){ super.initState(); rootBundle.loadString('assets/credits.md').then((v)=>setState(()=>_credits=v)); }
  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Short Excerpts', style: GoogleFonts.cinzelDecorative(fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      const _ExcerptCard(level:1, text:'Eph 1:3–10 — God’s plan to unite all things in Christ.'),
      const _ExcerptCard(level:2, text:'Eph 2:4–10 — Grace by faith; created for good works.'),
      const _ExcerptCard(level:3, text:'Eph 2:14–22 — One new humanity; God’s household.'),
      const _ExcerptCard(level:4, text:'Eph 4:1–6 — Walk worthy; one body, one Spirit, one hope.'),
      const _ExcerptCard(level:5, text:'Eph 5:1–2 — Imitate God; walk in love.'),
      const _ExcerptCard(level:6, text:'Eph 6:10–18 — Armor of God; pray at all times.'),
      const SizedBox(height: 24),
      Text('Credits', style: GoogleFonts.cinzelDecorative(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Markdown(data: _credits),
    ]);
  }
}
class _ExcerptCard extends StatelessWidget { final int level; final String text; const _ExcerptCard({required this.level, required this.text}); @override Widget build(BuildContext context){
  return Card(child: ListTile(title: Text('Chapter $level'), subtitle: Text(text), trailing: const Icon(Icons.play_arrow_rounded),
    onTap: ()=>Navigator.of(context).push(MaterialPageRoute(builder: (_)=>ScrollScene(level: level))),),).animate().fadeIn(duration: 250.ms, delay: (level*50).ms);
}}

class AboutScreen extends StatelessWidget { const AboutScreen({super.key}); @override Widget build(BuildContext context){
  return ListView(padding: const EdgeInsets.all(16), children:[
    Text('About', style: GoogleFonts.cinzelDecorative(fontSize: 24, fontWeight: FontWeight.w900)),
    const SizedBox(height: 8),
    const Text('A game-like, cartoon parchment journey through the New Testament letter to the Ephesians. '
        'Progress is saved locally. Audio is streamed from CC0 demo sources and can be replaced with local assets.',
        style: TextStyle(fontSize: 16, height: 1.5)),
    const SizedBox(height: 16),
    const Text('Tip: Replace audio URLs with local assets in Sfx class and add them to pubspec for offline builds.'),
  ]);
}}
DART

# Set title in web/index.html
perl -0777 -pe "s#<title>.*?</title>#<title>${APP_NAME}</title>#s" -i web/index.html || true

flutter pub get
echo "✅ Project created in $(pwd)"
echo "Run: cd $(pwd) && flutter run -d chrome"
popd >/dev/null
