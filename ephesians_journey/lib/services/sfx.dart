import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

class Sfx {
  static AudioPlayer? _ambient;
  static AudioPlayer? _pageTurn;
  static AudioPlayer? _correct;
  static AudioPlayer? _stamp;
  static AudioPlayer? _unlock;

  static DateTime _lastPageTurn = DateTime.fromMillisecondsSinceEpoch(0);

  static Future<void> init() async {
    final session = await AudioSession.instance;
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
      if ((e.message ?? '').contains('-11849') ||
          (e.message ?? '').contains('Operation Stopped')) {
        await p.stop();
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await p.setAsset(asset);
      } else {
        rethrow;
      }
    }
  }

  static Future<void> _recoverAnd(Future<void> Function() action,
      {Object? error}) async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await action();
  }
}
