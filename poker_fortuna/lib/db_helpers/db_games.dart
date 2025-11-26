// -----------------------------------------------------------------------
// Filename: db_games.dart
// Description: Thin facade that exposes simple, well-documented helpers
//              for creating games, managing players, and saving rounds.
//              Heavy lifting lives in the part files below to keep this
//              file readable.
// -----------------------------------------------------------------------

import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csc322_starter_app/providers/provider_user_profile.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firestore_keys.dart';

part 'db_games_core.dart';
part 'db_games_players.dart';
part 'db_games_rounds.dart';
part 'db_games_chips.dart';

class DbGames {
  DbGames._();

  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get _games =>
      _db.collection(FS_COL_GAMES);

  /// Returns true when a game with the given name already exists.
  static Future<bool> gameNameExists(String name) =>
      _gameNameExists(_games, name);

  /// Creates a game document and immediately deducts the buy-in
  /// from the creator's profile if needed.
  static Future<String> createGame({
    required ProviderUserProfile profile,
    String? name,
    double? minBuyIn,
    int? maxPlayers,
    double? smallBlind,
    double? bigBlind,
    bool allowRebuys = true,
  }) => _createGame(
    games: _games,
    profile: profile,
    name: name,
    minBuyIn: minBuyIn,
    maxPlayers: maxPlayers,
    smallBlind: smallBlind,
    bigBlind: bigBlind,
    allowRebuys: allowRebuys,
  );

  /// Marks a player inactive; closes the game if they were last to leave.
  static Future<void> leaveGame({
    required String gameId,
    required String userId,
  }) => _leaveGame(_games, _db, gameId, userId);

  /// Adds or re-activates a player and withdraws the min buy-in if required.
  static Future<void> addPlayerToGame({
    required String gameId,
    required ProviderUserProfile player,
  }) =>
      _addPlayerToGame(games: _games, db: _db, gameId: gameId, player: player);

static Future<void> buyPlayerBackIn({
    required String gameId,
    required ProviderUserProfile player,
  }) =>
      _buyPlayerBackIn(games: _games, db: _db, gameId: gameId, player: player);

  /// Updates core game-level settings.
  static Future<void> updateGameSettings({
    required String gameId,
    required String ownerUserId,
    required String name,
    required double minBuyIn,
    required int maxPlayers,
    required double smallBlind,
    required double bigBlind,
    required bool allowRebuys,
    String? notes,
  }) => _updateGameSettings(
    games: _games,
    gameId: gameId,
    ownerUserId: ownerUserId,
    name: name,
    minBuyIn: minBuyIn,
    maxPlayers: maxPlayers,
    smallBlind: smallBlind,
    bigBlind: bigBlind,
    allowRebuys: allowRebuys,
    notes: notes,
  );

  /// Round helpers.
  static Future<String> addRound({
    required String gameId,
    required int roundNumber,
    required String stage,
    required List<Map<String, dynamic>> players,
    required List<Map<String, dynamic>> tableCards,
    required int dealerIndex,
    required int smallBlindIndex,
    required int bigBlindIndex,
    required int potAmount,
  }) => _addRound(
    games: _games,
    gameId: gameId,
    roundNumber: roundNumber,
    stage: stage,
    players: players,
    tableCards: tableCards,
    dealerIndex: dealerIndex,
    smallBlindIndex: smallBlindIndex,
    bigBlindIndex: bigBlindIndex,
    potAmount: potAmount,
  );

  static Future<void> updateRound({
    required String gameId,
    required String roundId,
    required String stage,
    required List<Map<String, dynamic>> players,
    required List<Map<String, dynamic>> tableCards,
    List<Map<String, dynamic>>? showdownResults,
    int? dealerIndex,
    int? smallBlindIndex,
    int? bigBlindIndex,
    int? turnIndex,
    int? turnsLeft,
    int? highestBet,
    int? potAmount,
  }) => _updateRound(
    games: _games,
    gameId: gameId,
    roundId: roundId,
    stage: stage,
    players: players,
    tableCards: tableCards,
    showdownResults: showdownResults,
    dealerIndex: dealerIndex,
    smallBlindIndex: smallBlindIndex,
    bigBlindIndex: bigBlindIndex,
    turnIndex: turnIndex,
    turnsLeft: turnsLeft,
    highestBet: highestBet,
    potAmount: potAmount,
  );

  static Future<void> nextPlayerTurn({
    required String gameId,
    required String roundId,
    required int nextTurnIndex,
    int? turnsLeft,
  }) => _nextPlayerTurn(
    games: _games,
    gameId: gameId,
    roundId: roundId,
    nextTurnIndex: nextTurnIndex,
    turnsLeft: turnsLeft,
  );

  /// Chip accounting helper, exposed for other controllers.
  static Future<int?> deductFromProfile({
    required String userId,
    required int amount,
  }) => _deductChipsFromProfile(_db, userId, amount);

  static Future<void> foldPlayer({
    required String gameId,
    required String roundId,
    required int turnIndex,
  }) => _foldPlayer(gameId: gameId, roundId: roundId, turnIndex: turnIndex);

  static Future<int?> getSmallBlind(String gameId) async {
    final doc = await _games.doc(gameId).get();
    if (!doc.exists) return null;
    return (doc.data()?[FS_KEY_GAME_SMALL_BLIND_AMOUNT] ?? 0).toInt();
  }

  static Future<int?> getBigBlind(String gameId) async {
    final doc = await _games.doc(gameId).get();
    if (!doc.exists) return null;
    return (doc.data()?[FS_KEY_GAME_BIG_BLIND_AMOUNT] ?? 0).toInt();
  }

  static Future<int?> getHighestBet(String gameId, String roundId) async {
    final roundSnap = await _games
        .doc(gameId)
        .collection(FS_SUBCOL_ROUNDS)
        .doc(roundId)
        .get();

    if (!roundSnap.exists) return null;

    final data = roundSnap.data()!;
    return (data[FS_KEY_HIGHEST_BET_AMOUNT] ?? 0).toInt();
  }

  static Future<String?> getRoundPlayerIdFromIndex(
    String gameId,
    String roundId,
    int playerIndex,
  ) async {
    // final doc = await _games
    //     .doc(gameId)
    //     .collection(FS_SUBCOL_ROUNDS)
    //     .doc(roundId);
    // userId = doc.doc(FS_KEY_PLAYERS)[playerIndex][FS_KEY_PLAYER_USER_ID];

    final roundSnap = await _games
        .doc(gameId)
        .collection(FS_SUBCOL_ROUNDS)
        .doc(roundId)
        .get();

    if (!roundSnap.exists) return null;

    final data = roundSnap.data()!;
    final players = data[FS_KEY_PLAYERS] as List<dynamic>;

    final index = playerIndex; // example
    final player = players[index] as Map<String, dynamic>;
    final userId = player[FS_KEY_PLAYER_USER_ID];
    return userId;
  }

  static Future<void> addToPot({
    required String gameId,
    required String roundId,
    required int amount,
  }) => _addToPot(
    games: _games,
    gameId: gameId,
    roundId: roundId,
    amount: amount,
  );

  static Future<bool> getMucked(String uid) async {

    final doc = await _db.collection(FS_COL_IC_USER_PROFILES).doc(uid).get();

    final data = doc.data();
    return (data?[FS_KEY_AUTO_MUCK] as bool?) ?? false;
  }

  static Future<void> setMucked(bool mucked) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final userRef = _db.collection(FS_COL_IC_USER_PROFILES).doc(uid);

    await userRef.set({FS_KEY_AUTO_MUCK: mucked}, SetOptions(merge: true));
  }

  static Future<String> getAvatarSeed(String uid) async {
    final doc = await _db.collection(FS_COL_IC_USER_PROFILES).doc(uid).get();

    final data = doc.data();
    return (data?[FS_KEY_AVATAR_SEED] as String?) ?? 'pokerpal';
  }

  static Future<String?> randomizeAvatarSeed() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    final userRef = _db.collection(FS_COL_IC_USER_PROFILES).doc(uid);
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rand = Random.secure();

    String randomString = List.generate(
      12,
      (index) => chars[rand.nextInt(chars.length)],
    ).join();


    await userRef.set({FS_KEY_AVATAR_SEED: randomString}, SetOptions(merge: true));
    return randomString;
  }
}
