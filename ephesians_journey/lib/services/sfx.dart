import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

class Sfx {
  static AudioPlayer? _ambient;
  static AudioPlayer? _pageTurn;
  static AudioPlayer? _correct;
  static AudioPlayer? _stamp;
  static AudioPlayer? _unlock;
  static StreamSubscription<ProcessingState>? _ambientProcessingSubscription;

  static DateTime _lastPageTurn = DateTime.fromMillisecondsSinceEpoch(0);

  static bool _musicEnabled = true;
  static bool _effectsEnabled = true;
  static Completer<void>? _initCompleter;

  static bool get musicEnabled => _musicEnabled;
  static bool get effectsEnabled => _effectsEnabled;

  static Future<void> init() async {
    if (_ambient != null) return;
    if (_initCompleter != null) {
      return _initCompleter!.future;
    }

    _initCompleter = Completer<void>();

    try {
      await _configureSession();

      _ambient = AudioPlayer();
      _pageTurn = AudioPlayer();
      _correct = AudioPlayer();
      _stamp = AudioPlayer();
      _unlock = AudioPlayer();

      await Future.wait([
        _prepareAmbient(),
        _safeSetAsset(_pageTurn!, 'assets/audio/page_turn.mp3'),
        _safeSetAsset(_correct!, 'assets/audio/correct.mp3'),
        _safeSetAsset(_stamp!, 'assets/audio/stamp.mp3'),
        _safeSetAsset(_unlock!, 'assets/audio/unlock.mp3'),
      ]);

      _initCompleter!.complete();
    } catch (e, stack) {
      debugPrint('Sfx init failed: $e');
      debugPrintStack(stackTrace: stack);
      _ambient = _pageTurn = _correct = _stamp = _unlock = null;
      _initCompleter!.completeError(e, stack);
    } finally {
      _initCompleter = null;
    }
  }

  static Future<void> dispose() async {
    await _ambientProcessingSubscription?.cancel();
    _ambientProcessingSubscription = null;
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
    if (!_musicEnabled) return;
    try {
      await init();
    } catch (e) {
      debugPrint('Unable to prepare ambient audio: $e');
      return;
    }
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
    } catch (e) {
      debugPrint('Failed to stop ambient audio: $e');
    }
  }

  static Future<void> playPageTurn() async {
    if (!_effectsEnabled) return;
    final now = DateTime.now();
    if (now.difference(_lastPageTurn).inMilliseconds < 150) return;
    _lastPageTurn = now;
    await _playOneShot(_pageTurn, 'assets/audio/page_turn.mp3',
        assign: (p) => _pageTurn = p);
  }

  static Future<void> playCorrect() async {
    if (!_effectsEnabled) return;
    await _playOneShot(_correct, 'assets/audio/correct.mp3',
        assign: (p) => _correct = p);
  }

  static Future<void> playStamp() async {
    if (!_effectsEnabled) return;
    await _playOneShot(_stamp, 'assets/audio/stamp.mp3',
        assign: (p) => _stamp = p);
  }

  static Future<void> playUnlock() async {
    if (!_effectsEnabled) return;
    await _playOneShot(_unlock, 'assets/audio/unlock.mp3',
        assign: (p) => _unlock = p);
  }

  static Future<void> _playOneShot(AudioPlayer? player, String asset,
      {required void Function(AudioPlayer) assign}) async {
    try {
      await init();
    } catch (e) {
      debugPrint('Unable to prepare audio player for $asset: $e');
      return;
    }
    if (!_effectsEnabled) return;

    AudioPlayer target;
    if (player == null) {
      target = AudioPlayer();
      assign(target);
      await _safeSetAsset(target, asset);
    } else {
      target = player;
    }

    try {
      final processingState = target.playerState.processingState;
      if (processingState == ProcessingState.idle) {
        await _safeSetAsset(target, asset);
      }
      if (target.playing) {
        await target.pause();
      }
      await target.seek(Duration.zero);
      await target.play();
    } catch (e) {
      await _recoverAnd(() async {
        final np = AudioPlayer();
        assign(np);
        await _safeSetAsset(np, asset);
        await np.seek(Duration.zero);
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

  static Future<void> setMusicEnabled(bool enabled) async {
    _musicEnabled = enabled;
    if (!enabled) {
      await stopAmbient();
    } else {
      await playAmbient();
    }
  }

  static Future<void> setEffectsEnabled(bool enabled) async {
    _effectsEnabled = enabled;
  }

  static Future<void> _configureSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(AudioSessionConfiguration.music());
    } catch (e) {
      debugPrint('AudioSession unavailable: $e');
    }
  }

  static Future<void> _prepareAmbient() async {
    if (_ambient == null) return;
    try {
      await _ambient!.setAudioSource(
        AudioSource.asset('assets/audio/ambient.mp3'),
        preload: true,
      );
    } catch (e) {
      debugPrint('Ambient setup failed: $e');
      await _safeSetAsset(_ambient!, 'assets/audio/ambient.mp3');
    }
    await _ambientProcessingSubscription?.cancel();
    _ambientProcessingSubscription =
        _ambient!.processingStateStream.listen((state) async {
      if (state == ProcessingState.completed && _musicEnabled) {
        try {
          await _ambient!.seek(Duration.zero);
          await _ambient!.play();
        } catch (e) {
          debugPrint('Failed to restart ambient loop: $e');
        }
      }
    });
    await _ambient!.setLoopMode(LoopMode.one);
    await _ambient!.setVolume(0.12);
  }
}
