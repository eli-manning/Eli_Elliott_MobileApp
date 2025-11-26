part of 'db_games.dart';

Future<void> _leaveGame(
  CollectionReference<Map<String, dynamic>> games,
  FirebaseFirestore db,
  String gameId,
  String userId,
) async {
  final gameRef = games.doc(gameId);
  final userRef = db.collection(FS_COL_IC_USER_PROFILES).doc(userId);

  await db.runTransaction((tx) async {
    final snap = await tx.get(gameRef);
    if (!snap.exists) return;
    final data = snap.data() ?? <String, dynamic>{};

    final players = _normalizePlayers(data[FS_KEY_PLAYERS]);
    if (!players.containsKey(userId)) return;

    final player = Map<String, dynamic>.from(players[userId]!);
    // ensure we mark inactive even if already inactive in state
    final playerChips = (player[FS_KEY_CHIPS] as num?)?.toInt() ?? 0;
    if (playerChips > 0) {
      final userSnap = await tx.get(userRef);
      if (userSnap.exists) {
        final userData = userSnap.data() ?? {};
        final currentChips =
            (userData[FS_KEY_CHIPS] as num?)?.toInt() ?? 0;
        tx.update(userRef, {FS_KEY_CHIPS: currentChips + playerChips});
      }
    }

    player[FS_KEY_PLAYER_ACTIVE] = false;
    player[FS_KEY_CHIPS] = 0;
    players[userId] = player;

    final newCount = players.values
        .where((p) => p[FS_KEY_PLAYER_ACTIVE] != false)
        .length;

    final update = <String, dynamic>{
      FS_KEY_PLAYERS: players,
      FS_KEY_PLAYER_COUNT: newCount,
    };

    if (newCount == 0) {
      update[FS_KEY_STATUS] = 'inactive';
      update['endedAt'] = FieldValue.serverTimestamp();
    }

    tx.update(gameRef, update);
  });

  // Mirror inactive state into latest round so listeners update immediately.
  try {
    final rounds = games
        .doc(gameId)
        .collection(FS_SUBCOL_ROUNDS)
        .orderBy(FS_KEY_ROUND_NUMBER, descending: true)
        .limit(1);
    final snap = await rounds.get();
    if (snap.docs.isNotEmpty) {
      final roundRef = snap.docs.first.reference;
      final data = snap.docs.first.data();
      final List playersList = (data[FS_KEY_PLAYERS] as List?) ?? [];
      bool changed = false;
      final updated = playersList.map((p) {
        if (p is! Map) return Map<String, dynamic>.from({});
        final map = Map<String, dynamic>.from(p.cast<String, dynamic>());
        if (map[FS_KEY_PLAYER_USER_ID] == userId) {
          map[FS_KEY_PLAYER_ACTIVE] = false;
          map[FS_KEY_CHIPS] = 0;
          changed = true;
        }
        return map;
      }).toList();
      if (changed) {
        await roundRef.update({FS_KEY_PLAYERS: updated});
      }
    }
  } catch (_) {
    // best-effort; ignore errors
  }

  // Also mark inactive on the latest round so listeners update.
  try {
    final rounds = games
        .doc(gameId)
        .collection(FS_SUBCOL_ROUNDS)
        .orderBy(FS_KEY_ROUND_NUMBER, descending: true)
        .limit(1);
    final snap = await rounds.get();
    if (snap.docs.isNotEmpty) {
      final roundRef = snap.docs.first.reference;
      final data = snap.docs.first.data();
      final List players = (data[FS_KEY_PLAYERS] as List?) ?? [];
      bool changed = false;
      final List<Map<String, dynamic>> updated = players.map((p) {
        if (p is! Map) return Map<String, dynamic>.from({});
        final map = Map<String, dynamic>.from(p.cast<String, dynamic>());
        if (map[FS_KEY_PLAYER_USER_ID] == userId) {
          map[FS_KEY_PLAYER_ACTIVE] = false;
          map[FS_KEY_CHIPS] = 0;
          changed = true;
        }
        return map;
      }).toList();
      if (changed) {
        await roundRef.update({FS_KEY_PLAYERS: updated});
      }
    }
  } catch (_) {
    // best-effort; ignore errors
  }
}
Future<void> _buyPlayerBackIn({
  required CollectionReference<Map<String, dynamic>> games,
  required FirebaseFirestore db,
  required String gameId,
  required ProviderUserProfile player,
}) async {
  final gameRef = games.doc(gameId);
  final userRef = db.collection(FS_COL_IC_USER_PROFILES).doc(player.uid);

  await db.runTransaction((tx) async {
    final gameSnap = await tx.get(gameRef);
    if (!gameSnap.exists) return;

    final data = gameSnap.data() ?? <String, dynamic>{};
    final int minBuyIn = (data[FS_KEY_GAME_MIN_BUY_IN] as num?)?.toInt() ?? 0;

    final existingPlayers = _normalizePlayers(data[FS_KEY_PLAYERS]);
    final hasExisting = existingPlayers.containsKey(player.uid);

    // Check player's existing status in the game array
    final existingPlayerChipsInGame = hasExisting
        ? (existingPlayers[player.uid]?[FS_KEY_CHIPS] as num?)?.toInt() ?? 0
        : 0;

    final bool isCurrentlyActive =
        hasExisting &&
        (existingPlayers[player.uid]?[FS_KEY_PLAYER_ACTIVE] != false);

    // Collect buy-in ONLY if they are not already active AND they are either new or re-buying
    final bool shouldCollectBuyIn = minBuyIn > 0 && !isCurrentlyActive;

    int chipsToReceive = 0;

    if (shouldCollectBuyIn) {
      final userSnap = await tx.get(userRef);
      if (userSnap.exists) {
        final userData = userSnap.data() ?? {};
        final currentChips = (userData[FS_KEY_CHIPS] as num?)?.toInt() ?? 0;

        if (currentChips >= minBuyIn) {
          // Player has enough chips: collect buy-in
          final updatedChips = max(currentChips - minBuyIn, 0);
          tx.update(userRef, {FS_KEY_CHIPS: updatedChips});
          player.chips = updatedChips;
          chipsToReceive = minBuyIn;
        } else {
          // Player does NOT have enough chips: receives 0 chips
          chipsToReceive = 0;
        }
      }
    } else if (hasExisting) {
      // Player is re-entering but NOT buying in (e.g., they were inactive but still had chips, or they had 0 and shouldn't get more).
      chipsToReceive = existingPlayerChipsInGame;
    } else {
      // New player with 0 buy-in required (minBuyIn == 0)
      chipsToReceive = minBuyIn;
    }

    final updatedPlayer = hasExisting
        ? Map<String, dynamic>.from(existingPlayers[player.uid]!)
        : <String, dynamic>{FS_KEY_PLAYER_USER_ID: player.uid};

    updatedPlayer[FS_KEY_PLAYER_DISPLAY_NAME] = player.wholeName;
    updatedPlayer[FS_KEY_PLAYER_ACTIVE] = true;

    // Assign chips based on the logic above
    updatedPlayer[FS_KEY_CHIPS] = chipsToReceive;

    existingPlayers[player.uid] = updatedPlayer;

    final activeCount = existingPlayers.values
        .where((p) => p[FS_KEY_PLAYER_ACTIVE] != false)
        .length;
    if (activeCount == 0) return;

    tx.update(gameRef, {
      FS_KEY_STATUS: 'active',
      FS_KEY_PLAYERS: existingPlayers,
      FS_KEY_PLAYER_COUNT: activeCount,
    });
  });
}

Future<void> _addPlayerToGame({
  required CollectionReference<Map<String, dynamic>> games,
  required FirebaseFirestore db,
  required String gameId,
  required ProviderUserProfile player,
}) async {
  final gameRef = games.doc(gameId);
  final userRef = db.collection(FS_COL_IC_USER_PROFILES).doc(player.uid);

  await db.runTransaction((tx) async {
    final gameSnap = await tx.get(gameRef);
    if (!gameSnap.exists) return;

    final data = gameSnap.data() ?? <String, dynamic>{};
    final int minBuyIn = (data[FS_KEY_GAME_MIN_BUY_IN] as num?)?.toInt() ?? 0;

    final existingPlayers = _normalizePlayers(data[FS_KEY_PLAYERS]);
    final hasExisting = existingPlayers.containsKey(player.uid);

    // Check player's existing status in the game array
    final existingPlayerChipsInGame = hasExisting
        ? (existingPlayers[player.uid]?[FS_KEY_CHIPS] as num?)?.toInt() ?? 0
        : 0;

    final bool isCurrentlyActive =
        hasExisting &&
        (existingPlayers[player.uid]?[FS_KEY_PLAYER_ACTIVE] != false);

    // Collect buy-in ONLY if they are not already active AND they are either new or re-buying
    final bool shouldCollectBuyIn = minBuyIn > 0 && !isCurrentlyActive;

    int chipsToReceive = 0;

    if (shouldCollectBuyIn) {
      final userSnap = await tx.get(userRef);
      if (userSnap.exists) {
        final userData = userSnap.data() ?? {};
        final currentChips = (userData[FS_KEY_CHIPS] as num?)?.toInt() ?? 0;

        if (currentChips >= minBuyIn) {
          // Player has enough chips: collect buy-in
          final updatedChips = max(currentChips - minBuyIn, 0);
          tx.update(userRef, {FS_KEY_CHIPS: updatedChips});
          player.chips = updatedChips;
          chipsToReceive = minBuyIn;
        } else {
          // Player does NOT have enough chips: receives 0 chips
          chipsToReceive = 0;
        }
      }
    } else if (hasExisting) {
      // Player is re-entering but NOT buying in (e.g., they were inactive but still had chips, or they had 0 and shouldn't get more).
      chipsToReceive = existingPlayerChipsInGame;
    } else {
      // New player with 0 buy-in required (minBuyIn == 0)
      chipsToReceive = minBuyIn;
    }

    final updatedPlayer = hasExisting
        ? Map<String, dynamic>.from(existingPlayers[player.uid]!)
        : <String, dynamic>{FS_KEY_PLAYER_USER_ID: player.uid};

    updatedPlayer[FS_KEY_PLAYER_DISPLAY_NAME] = player.wholeName;
    updatedPlayer[FS_KEY_PLAYER_ACTIVE] = true;

    // Assign chips based on the logic above
    updatedPlayer[FS_KEY_CHIPS] = chipsToReceive;

    existingPlayers[player.uid] = updatedPlayer;

    final activeCount = existingPlayers.values
        .where((p) => p[FS_KEY_PLAYER_ACTIVE] != false)
        .length;
    if (activeCount == 0) return;

    tx.update(gameRef, {
      FS_KEY_STATUS: 'active',
      FS_KEY_PLAYERS: existingPlayers,
      FS_KEY_PLAYER_COUNT: activeCount,
    });
  });
}

Map<String, Map<String, dynamic>> _normalizePlayers(dynamic rawPlayers) {
  final Map<String, Map<String, dynamic>> players = {};

  if (rawPlayers is Map) {
    rawPlayers.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        final entry = Map<String, dynamic>.from(value);
        final chips = (entry[FS_KEY_CHIPS] as num?)?.toInt() ?? 0;
        if (chips <= 0) entry[FS_KEY_PLAYER_ACTIVE] = false;
        players[key] = entry;
      } else if (value is Map) {
        final entry = Map<String, dynamic>.from(value.cast<String, dynamic>());
        final chips = (entry[FS_KEY_CHIPS] as num?)?.toInt() ?? 0;
        if (chips <= 0) entry[FS_KEY_PLAYER_ACTIVE] = false;
        players[key] = entry;
      }
    });
  } else if (rawPlayers is List) {
    for (final entry in rawPlayers) {
      if (entry is Map && entry.containsKey(FS_KEY_PLAYER_USER_ID)) {
        final mapEntry = Map<String, dynamic>.from(
          entry.cast<String, dynamic>(),
        );
        final chips = (mapEntry[FS_KEY_CHIPS] as num?)?.toInt() ?? 0;
        if (chips <= 0) mapEntry[FS_KEY_PLAYER_ACTIVE] = false;
        final uid = mapEntry[FS_KEY_PLAYER_USER_ID] as String?;
        if (uid != null) {
          players[uid] = mapEntry;
        }
      }
    }
  }

  return players;
}

Future<void> _foldPlayer({
  required String gameId,
  required String roundId,
  required int turnIndex,
}) async {
  final roundRef = FirebaseFirestore.instance
      .collection(FS_COL_GAMES)
      .doc(gameId)
      .collection(FS_SUBCOL_ROUNDS)
      .doc(roundId);

  final snapshot = await roundRef.get();
  if (!snapshot.exists) return;

  final data = snapshot.data();
  if (data == null) return;

  final players = List<Map<String, dynamic>>.from(data[FS_KEY_PLAYERS] ?? []);

  if (turnIndex < 0 || turnIndex >= players.length) return;

  players[turnIndex][FS_KEY_HAS_FOLDED] = true;

  await roundRef.update({FS_KEY_PLAYERS: players});
}
