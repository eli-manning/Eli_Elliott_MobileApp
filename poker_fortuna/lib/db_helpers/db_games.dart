// -----------------------------------------------------------------------
// Filename: db_games.dart
// Creation Date: 10/30/2025
// Description: Minimal Firestore helpers for games and rounds.
// -----------------------------------------------------------------------

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_keys.dart';

//////////////////////////////////////////////////////////////////////////
// Firestore helper
//////////////////////////////////////////////////////////////////////////
class DbGames {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get _games =>
      _db.collection(FS_COL_GAMES);

  /// Creates a game document in Firestore and returns the new id.
  static Future<String> createGame({required String createdBy}) async {
    final docRef = await _games.add({
      FS_KEY_CREATED_BY: createdBy,
      FS_KEY_CREATED_AT: FieldValue.serverTimestamp(),
      FS_KEY_STATUS: 'active',
    });
    return docRef.id;
  }

  /// Adds a round beneath the given game and returns the new round id.
  static Future<String> addRound({
    required String gameId,
    required int roundNumber,
    required String stage,
    required List<Map<String, dynamic>> players,
    required List<Map<String, dynamic>> tableCards,
  }) async {
    final rounds = _games.doc(gameId).collection(FS_SUBCOL_ROUNDS);
    final docRef = await rounds.add({
      FS_KEY_ROUND_NUMBER: roundNumber,
      FS_KEY_ROUND_STAGE: stage,
      FS_KEY_PLAYERS: players,
      FS_KEY_TABLE_CARDS: tableCards,
      FS_KEY_CREATED_AT: FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }
  /// Adds all players to game
  static Future<void> addPlayersToGame({
    required String gameId,
    required List<Map<String, dynamic>> players,
  }) async {
    final gameRef = _games.doc(gameId);
    await gameRef.update({
      FS_KEY_PLAYERS: players,
    });
  }

  static Future<void> updateRound({
    required String gameId,
    required String roundId,
    required String stage,
    required List<Map<String, dynamic>> players,
    required List<Map<String, dynamic>> tableCards,
  }) async {
    final roundRef = _games.doc(gameId).collection(FS_SUBCOL_ROUNDS).doc(roundId);
    await roundRef.update({
      FS_KEY_ROUND_STAGE: stage,
      FS_KEY_PLAYERS: players,
      FS_KEY_TABLE_CARDS: tableCards,
    });
  }
}
