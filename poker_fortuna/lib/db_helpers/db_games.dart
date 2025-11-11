// -----------------------------------------------------------------------
// Filename: db_games.dart
// Creation Date: 10/30/2025
// Description: Minimal Firestore helpers for games and rounds.
// -----------------------------------------------------------------------

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////
import 'dart:math';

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

  // helper method to check if game with game name exists
  static Future<bool> gameNameExists(String name) async {
    final querySnapshot = await _games
        .where(FS_KEY_GAME_NAME, isEqualTo: name)
        .limit(1)
        .get();
    return querySnapshot.docs.isNotEmpty;
  }

  /// Creates a game document in Firestore and returns the new id.
  static Future<String> createGame({
    required ProviderUserProfile profile,
    String? name,
    double? minBuyIn,
    int? maxPlayers,
    double? smallBlind,
    double? bigBlind,
    bool allowRebuys = true,
    String? notes,
  }) async {
    final minBuyInInt = minBuyIn?.toInt() ?? 0;

    final payload = <String, dynamic>{
      FS_KEY_OWNER: profile.uid,
      FS_KEY_CREATED_BY: profile.uid,
      FS_KEY_CREATED_AT: FieldValue.serverTimestamp(),
      FS_KEY_STATUS: 'active',
      FS_KEY_PLAYER_COUNT: 1,
      FS_KEY_PLAYERS: {
        profile.uid: {
          FS_KEY_PLAYER_USER_ID: profile.uid,
          FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
          FS_KEY_PLAYER_ACTIVE: true,
          FS_KEY_CHIPS: minBuyInInt,
        },
      },
    };

    if (name != null && name.trim().isNotEmpty) {
      payload[FS_KEY_GAME_NAME] = name.trim();
    }
    if (minBuyIn != null) {
      payload[FS_KEY_GAME_MIN_BUY_IN] = minBuyIn;
    }
    if (maxPlayers != null) {
      payload[FS_KEY_GAME_MAX_PLAYERS] = maxPlayers;
    }
    if (smallBlind != null) {
      payload[FS_KEY_GAME_SMALL_BLIND_AMOUNT] = smallBlind;
    }
    if (bigBlind != null) {
      payload[FS_KEY_GAME_BIG_BLIND_AMOUNT] = bigBlind;
    }
    payload[FS_KEY_GAME_ALLOW_REBUYS] = allowRebuys;
    if (notes != null && notes.trim().isNotEmpty) {
      payload[FS_KEY_GAME_NOTES] = notes.trim();
    }

    final docRef = await _games.add(payload);

    if (minBuyInInt > 0) {
      final updatedChips = await _deductChipsFromProfile(
        profile.uid,
        minBuyInInt,
      );
      if (updatedChips != null) {
        profile.chips = updatedChips;
      }
    }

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
      final rawPlayers = data[FS_KEY_PLAYERS];
      final players = <String, Map<String, dynamic>>{};
      if (rawPlayers is Map) {
        rawPlayers.forEach((key, value) {
          if (value is Map<String, dynamic>) {
            players[key] = Map<String, dynamic>.from(value);
          } else if (value is Map) {
            players[key] = Map<String, dynamic>.from(
              value.cast<String, dynamic>(),
            );
          }
        });
      } else if (rawPlayers is List) {
        for (final entry in rawPlayers) {
          if (entry is Map && entry.containsKey(FS_KEY_PLAYER_USER_ID)) {
            final mapEntry = Map<String, dynamic>.from(
              entry.cast<String, dynamic>(),
            );
            final uid = mapEntry[FS_KEY_PLAYER_USER_ID] as String?;
            if (uid != null) {
              players[uid] = mapEntry;
            }
          }
        }
      }

      if (!players.containsKey(userId)) return;

      final player = Map<String, dynamic>.from(players[userId]!);
      player[FS_KEY_PLAYER_ACTIVE] = false;
      players[userId] = player;

      final newCount = players.values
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
    required int dealerIndex,
    required int smallBlindIndex, 
    required int bigBlindIndex,
  }) async {
    final rounds = _games.doc(gameId).collection(FS_SUBCOL_ROUNDS);
    final docRef = await rounds.add({
      FS_KEY_ROUND_NUMBER: roundNumber,
      FS_KEY_ROUND_STAGE: stage,
      FS_KEY_PLAYERS: players,
      FS_KEY_TABLE_CARDS: tableCards,
      FS_KEY_CREATED_AT: FieldValue.serverTimestamp(),
      FS_KEY_DEALER_INDEX: dealerIndex,
      FS_KEY_SMALL_BLIND_INDEX: smallBlindIndex,
      FS_KEY_BIG_BLIND_INDEX: bigBlindIndex,
      FS_KEY_TURN_INDEX: smallBlindIndex,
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
    final int minBuyIn =
        (data?[FS_KEY_GAME_MIN_BUY_IN] as num?)?.toInt() ?? 0;

    final existingPlayers = <String, Map<String, dynamic>>{};

    if (data != null && data.containsKey(FS_KEY_PLAYERS)) {
      final rawPlayers = data[FS_KEY_PLAYERS];
      if (rawPlayers is Map) {
        rawPlayers.forEach((key, value) {
          if (value is Map<String, dynamic>) {
            existingPlayers[key] = Map<String, dynamic>.from(value);
          } else if (value is Map) {
            existingPlayers[key] = Map<String, dynamic>.from(
              value.cast<String, dynamic>(),
            );
          }
        });
      } else if (rawPlayers is List) {
        for (final entry in rawPlayers) {
          if (entry is Map && entry.containsKey(FS_KEY_PLAYER_USER_ID)) {
            final mapEntry = Map<String, dynamic>.from(
              entry.cast<String, dynamic>(),
            );
            final uid = mapEntry[FS_KEY_PLAYER_USER_ID] as String?;
            if (uid != null) {
              existingPlayers[uid] = mapEntry;
            }
          }
        }
      }
    }

    // Create new player entry
    final newPlayer = {
      FS_KEY_PLAYER_USER_ID: player.uid,
      FS_KEY_PLAYER_DISPLAY_NAME: player.wholeName,
      FS_KEY_PLAYER_ACTIVE: true,
      FS_KEY_CHIPS: minBuyIn,
    };

    final hasExisting = existingPlayers.containsKey(player.uid);
    final bool isCurrentlyActive = hasExisting &&
        (existingPlayers[player.uid]?[FS_KEY_PLAYER_ACTIVE] != false);
    final bool shouldCollectBuyIn = minBuyIn > 0 && !isCurrentlyActive;
    if (shouldCollectBuyIn) {
      final updatedChips = await _deductChipsFromProfile(
        player.uid,
        minBuyIn,
      );
      if (updatedChips != null) {
        player.chips = updatedChips;
      }
    }
    if (hasExisting) {
      final updatedPlayer = Map<String, dynamic>.from(
        existingPlayers[player.uid]!,
      );
      updatedPlayer[FS_KEY_PLAYER_DISPLAY_NAME] = player.wholeName;
      updatedPlayer[FS_KEY_PLAYER_ACTIVE] = true;
      if (shouldCollectBuyIn) {
        updatedPlayer[FS_KEY_CHIPS] = minBuyIn;
      } else {
        updatedPlayer[FS_KEY_CHIPS] ??= minBuyIn;
      }
      existingPlayers[player.uid] = updatedPlayer;
    } else {
      existingPlayers[player.uid] = Map<String, dynamic>.from(newPlayer);
    }

    final activeCount = existingPlayers.values
        .where((p) => p[FS_KEY_PLAYER_ACTIVE] != false)
        .length;

    if (activeCount > 0) {
      await gameRef.update({'status': 'active'});
    }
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
  }) async {
    final update = <String, dynamic>{
      FS_KEY_OWNER: ownerUserId,
      FS_KEY_CREATED_BY: ownerUserId,
      FS_KEY_GAME_NAME: name.trim(),
      FS_KEY_GAME_MIN_BUY_IN: minBuyIn,
      FS_KEY_GAME_MAX_PLAYERS: maxPlayers,
      FS_KEY_GAME_SMALL_BLIND_AMOUNT: smallBlind,
      FS_KEY_GAME_BIG_BLIND_AMOUNT: bigBlind,
      FS_KEY_GAME_ALLOW_REBUYS: allowRebuys,
    };

    if (notes != null && notes.trim().isNotEmpty) {
      update[FS_KEY_GAME_NOTES] = notes.trim();
    } else {
      update[FS_KEY_GAME_NOTES] = FieldValue.delete();
    }

    await _games.doc(gameId).update(update);
  }

  static Future<void> updateRound({
    required String gameId,
    required String roundId,
    required String stage,
    required List<Map<String, dynamic>> players,
    required List<Map<String, dynamic>> tableCards,
    int? turnIndex,
  }) async {
    final roundRef = _games
        .doc(gameId)
        .collection(FS_SUBCOL_ROUNDS)
        .doc(roundId);
    final payload = <String, dynamic>{
    FS_KEY_ROUND_STAGE: stage,
    FS_KEY_PLAYERS: players,
    FS_KEY_TABLE_CARDS: tableCards,
  };
  if (turnIndex != null) {
    payload[FS_KEY_TURN_INDEX] = turnIndex;
  }
  await roundRef.update(payload);
  }
  static Future<void> nextPlayerTurn({
    required String gameId,
    required String roundId,
    required int nextTurnIndex,
  }) async {
    final roundRef = _games
        .doc(gameId)
        .collection(FS_SUBCOL_ROUNDS)
        .doc(roundId);
    await roundRef.update({
      FS_KEY_TURN_INDEX: nextTurnIndex,
    });
  }

  static Future<int?> _deductChipsFromProfile(
    String userId,
    int amount,
  ) async {
    if (amount <= 0) return null;
    final userRef = _db.collection(FS_COL_IC_USER_PROFILES).doc(userId);

    try {
      return await _db.runTransaction((tx) async {
        final snap = await tx.get(userRef);
        if (!snap.exists) return null;
        final data = snap.data() ?? {};
        final current = (data[FS_KEY_CHIPS] as num?)?.toInt() ?? 0;
        final updated = max(current - amount, 0);
        tx.update(userRef, {FS_KEY_CHIPS: updated});
        return updated;
      });
    } catch (_) {
      return null;
    }
  }
}
