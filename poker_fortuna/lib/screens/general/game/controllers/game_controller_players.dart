part of 'game_controller.dart';

/// Issues a Firestore leave request if we currently track a game + user id.
Future<void> leaveGameIfNeeded(GameController controller) async {
  final gameId = controller.viewState.activeGameId;
  final uid = controller._profile.uid;
  if (gameId == null || gameId.isEmpty || uid.isEmpty) return;

  try {
    await DbGames.leaveGame(gameId: gameId, userId: uid);
  } catch (e) {
    debugPrint('Failed to leave game: $e');
  }
}

/// Loads active players from the game document with sensible defaults.
Future<List<Map<String, dynamic>>> fetchActivePlayers({
  required GameController controller,
  required ProviderUserProfile profile,
  BuildContext? context,
}) async {
  final fallback = [
    {
      FS_KEY_PLAYER_USER_ID: profile.uid,
      FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
      FS_KEY_CHIPS: profile.chips,
    },
  ];

  final gameId = controller.viewState.activeGameId;
  if (gameId == null) return fallback;

  try {
    final doc = await FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .doc(gameId)
        .get();
    final data = doc.data();
    if (data == null) return fallback;

    final gameData = data;
    final minBuyIn = parseToInt(
      gameData[FS_KEY_GAME_MIN_BUY_IN],
      fallback: 0,
    );

    final activePlayers = _activePlayersFromRaw(
      data[FS_KEY_PLAYERS],
      minBuyIn,
    );
    return activePlayers.isEmpty ? fallback : activePlayers;
  } catch (_) {
    if (context != null) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'Unable to load players for this game. Using local data.',
        context,
      );
    }
    return fallback;
  }
}

/// Returns a stable player order for dealing and role assignment.
List<Map<String, dynamic>> orderPlayersForRoundInternal(
  GameController controller,
  List<Map<String, dynamic>> players,
) {
  if (players.length <= 1) {
    return List<Map<String, dynamic>>.from(players);
  }

  final lastOrder = controller.viewState.playersWithRoles
      .map((p) => (p[FS_KEY_PLAYER_USER_ID] as String?) ?? '')
      .where((uid) => uid.isNotEmpty)
      .toList();

  final ordered = List<Map<String, dynamic>>.from(players);
  ordered.sort((a, b) {
    final uidA = (a[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    final uidB = (b[FS_KEY_PLAYER_USER_ID] as String?) ?? '';

    if (lastOrder.isNotEmpty) {
      final idxA = lastOrder.indexOf(uidA);
      final idxB = lastOrder.indexOf(uidB);
      if (idxA != idxB) {
        if (idxA == -1) return 1;
        if (idxB == -1) return -1;
        return idxA.compareTo(idxB);
      }
    }

    final nameA = ((a[FS_KEY_PLAYER_DISPLAY_NAME] as String?) ?? '')
        .toLowerCase();
    final nameB = ((b[FS_KEY_PLAYER_DISPLAY_NAME] as String?) ?? '')
        .toLowerCase();
    final byName = nameA.compareTo(nameB);
    if (byName != 0) return byName;
    return uidA.compareTo(uidB);
  });

  return ordered;
}

void _maybeAddActivePlayer({
  required Map<String, dynamic> entry,
  required int minBuyIn,
  required List<Map<String, dynamic>> target,
}) {
  final uid = (entry[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
  if (uid.isEmpty) return;

  final chips = parseToInt(entry[FS_KEY_CHIPS], fallback: minBuyIn);
  target.add({
    FS_KEY_PLAYER_USER_ID: uid,
    FS_KEY_PLAYER_DISPLAY_NAME:
        entry[FS_KEY_PLAYER_DISPLAY_NAME] ?? '',
    FS_KEY_CHIPS: chips,
    FS_KEY_PLAYER_ACTIVE: entry[FS_KEY_PLAYER_ACTIVE] != false,
  });
}

List<Map<String, dynamic>> _activePlayersFromRaw(
  dynamic rawPlayers,
  int minBuyIn,
) {
  final activePlayers = <Map<String, dynamic>>[];

  if (rawPlayers is List) {
    for (final value in rawPlayers) {
      if (value is! Map) continue;
      _maybeAddActivePlayer(
        entry: Map<String, dynamic>.from(value.cast<String, dynamic>()),
        minBuyIn: minBuyIn,
        target: activePlayers,
      );
    }
  } else if (rawPlayers is Map) {
    rawPlayers.forEach((key, value) {
      if (value is! Map) return;
      final entry = Map<String, dynamic>.from(
        value.cast<String, dynamic>(),
      );
      entry.putIfAbsent(FS_KEY_PLAYER_USER_ID, () => key);
      _maybeAddActivePlayer(
        entry: entry,
        minBuyIn: minBuyIn,
        target: activePlayers,
      );
    });
  }

  return activePlayers;
}
