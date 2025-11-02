import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/sfx.dart';

class SettingsController extends ChangeNotifier {
  SettingsController._();

  static final SettingsController _instance = SettingsController._();

  factory SettingsController() => _instance;

  static const _kMusicKey = 'ephesians_settings_music_enabled';
  static const _kEffectsKey = 'ephesians_settings_effects_enabled';

  bool _initialized = false;
  bool _musicEnabled = true;
  bool _effectsEnabled = true;

  bool get musicEnabled => _musicEnabled;
  bool get effectsEnabled => _effectsEnabled;

  Future<void> load() async {
    if (_initialized) return;

    final prefs = await SharedPreferences.getInstance();
    _musicEnabled = prefs.getBool(_kMusicKey) ?? true;
    _effectsEnabled = prefs.getBool(_kEffectsKey) ?? true;
    _initialized = true;

    await Sfx.setMusicEnabled(_musicEnabled);
    await Sfx.setEffectsEnabled(_effectsEnabled);

    notifyListeners();
  }

  Future<void> toggleMusic(bool enabled) async {
    _musicEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kMusicKey, enabled);
    await Sfx.setMusicEnabled(enabled);
    notifyListeners();
  }

  Future<void> toggleEffects(bool enabled) async {
    _effectsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEffectsKey, enabled);
    await Sfx.setEffectsEnabled(enabled);
    notifyListeners();
  }
}
