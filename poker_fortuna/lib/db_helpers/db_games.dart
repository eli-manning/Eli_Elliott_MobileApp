// -----------------------------------------------------------------------
// Filename: db_games.dart
// Creation Date: 10/30/2025
// Description: Minimal Firestore helpers for games and rounds.
// -----------------------------------------------------------------------

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csc322_starter_app/providers/provider_user_profile.dart';

import 'firestore_keys.dart';

//////////////////////////////////////////////////////////////////////////
// Firestore helper
//////////////////////////////////////////////////////////////////////////
class DbGames {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get _games =>
      _db.collection(FS_COL_GAMES);

  /// Creates a game document in Firestore and returns the new id.
  static Future<String> createGame({
    required ProviderUserProfile profile,
  }) async {
    final docRef = await _games.add({
      FS_KEY_CREATED_BY: profile.uid,
      FS_KEY_CREATED_AT: FieldValue.serverTimestamp(),
      FS_KEY_STATUS: 'active',
      FS_KEY_PLAYER_COUNT: 1,
      FS_KEY_PLAYERS: [
        {
          FS_KEY_PLAYER_USER_ID: profile.uid,
          FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
          FS_KEY_PLAYER_ACTIVE: true,
        },
      ],
    });
    return docRef.id;
  }

  static Future<void> leaveGame({
    required String gameId,
    required String userId,
  }) async {
    final gameRef = _games.doc(gameId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(gameRef);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;

      // Normalize current players as a List<Map<String, dynamic>>
      List<Map<String, dynamic>> players = [];
      if (data[FS_KEY_PLAYERS] is List) {
        players = List<Map<String, dynamic>>.from(
          (data[FS_KEY_PLAYERS] as List).map(
            (e) => Map<String, dynamic>.from(e),
          ),
        );
      } else if (data[FS_KEY_PLAYERS] is Map) {
        players = [Map<String, dynamic>.from(data[FS_KEY_PLAYERS])];
      }

      final index = players.indexWhere(
        (p) => p[FS_KEY_PLAYER_USER_ID] == userId,
      );
      if (index == -1) return;

      final player = Map<String, dynamic>.from(players[index]);
      player[FS_KEY_PLAYER_ACTIVE] = false;
      players[index] = player;

      final newCount = players
          .where((p) => p[FS_KEY_PLAYER_ACTIVE] != false)
          .length;

      final update = <String, dynamic>{
        FS_KEY_PLAYERS: players,
        FS_KEY_PLAYER_COUNT: newCount,
      };

      // If last player left, optionally close out the game
      if (newCount == 0) {
        update[FS_KEY_STATUS] = 'inactive';
        update['endedAt'] = FieldValue.serverTimestamp(); // optional field
      }

      tx.update(gameRef, update);
    });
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
  /// Adds a player to an existing game document in Firestore.
  static Future<void> addPlayerToGame({
    required String gameId,
    required ProviderUserProfile player,
  }) async {
    final gameRef = _games.doc(gameId);

    // Fetch current players
    final snapshot = await gameRef.get();
    final data = snapshot.data();

    List<Map<String, dynamic>> existingPlayers = [];

    if (data != null && data.containsKey(FS_KEY_PLAYERS)) {
      final rawPlayers = data[FS_KEY_PLAYERS];
      if (rawPlayers is List) {
        existingPlayers = List<Map<String, dynamic>>.from(rawPlayers);
      } else if (rawPlayers is Map) {
        // Handle older structure if FS_KEY_PLAYERS was a map instead of list
        existingPlayers = [Map<String, dynamic>.from(rawPlayers)];
      }
    }

    // Create new player entry
    final newPlayer = {
      FS_KEY_PLAYER_USER_ID: player.uid,
      FS_KEY_PLAYER_DISPLAY_NAME: player.wholeName,
      FS_KEY_PLAYER_ACTIVE: true,
    };

    // Avoid adding duplicates
    final existingIndex = existingPlayers.indexWhere(
      (p) => p[FS_KEY_PLAYER_USER_ID] == player.uid,
    );

    if (existingIndex == -1) {
      existingPlayers.add(newPlayer);
    } else {
      final updatedPlayer = Map<String, dynamic>.from(
        existingPlayers[existingIndex],
      );
      updatedPlayer[FS_KEY_PLAYER_DISPLAY_NAME] = player.wholeName;
      updatedPlayer[FS_KEY_PLAYER_ACTIVE] = true;
      existingPlayers[existingIndex] = updatedPlayer;
    }

    final activeCount = existingPlayers
        .where((p) => p[FS_KEY_PLAYER_ACTIVE] != false)
        .length;

    if (activeCount == 0) {
      // Should never happen because at least the caller is active now.
      return;
    }

    // Update Firestore
    await gameRef.update({
      FS_KEY_PLAYERS: existingPlayers,
      FS_KEY_PLAYER_COUNT: activeCount,
    });
  }

  static Future<void> updateRound({
    required String gameId,
    required String roundId,
    required String stage,
    required List<Map<String, dynamic>> players,
    required List<Map<String, dynamic>> tableCards,
  }) async {
    final roundRef = _games
        .doc(gameId)
        .collection(FS_SUBCOL_ROUNDS)
        .doc(roundId);
    await roundRef.update({
      FS_KEY_ROUND_STAGE: stage,
      FS_KEY_PLAYERS: players,
      FS_KEY_TABLE_CARDS: tableCards,
    });
  }
}
