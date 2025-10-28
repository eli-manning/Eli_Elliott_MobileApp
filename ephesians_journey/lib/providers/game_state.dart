import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GameState extends ChangeNotifier {
  GameState._internal();
  static final GameState _instance = GameState._internal();
  factory GameState() => _instance;

  static const _kUnlockedKey = 'ephesians_unlocked_level';
  static const _kTokensKey = 'ephesians_tokens';
  static const _kScoresKey = 'ephesians_scores';

  int unlockedLevel = 1;
  final Map<String, String> tokens = {};
  final Map<int, int> chapterScores = {};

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

  int getTotalScore() =>
      chapterScores.values.fold(0, (sum, score) => sum + score);

  double getCompletionPercentage() => (unlockedLevel - 1) / 6;
}
