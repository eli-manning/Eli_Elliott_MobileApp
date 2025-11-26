part of 'game_controller.dart';

Future<void> handleCall(GameController controller, String playerId) async {
  final state = controller.viewState;

  final currentBets = {...state.playerBets};
  final previousBet = currentBets[playerId] ?? 0;
  final int currentHighBet = currentBets.values.fold<int>(
    0,
    (a, b) => a > b ? a : b,
  );

  final int callAmount = max(0, currentHighBet - previousBet);
  if (callAmount <= 0) return;

  final betUpdate = _prepareBetUpdate(controller, playerId, callAmount);
  if (betUpdate == null) return;

  final int betAmount = betUpdate.betAmount;

  currentBets[playerId] = previousBet + betAmount;

  final int newPot = state.potAmount + betAmount;
  final int newCurrentBet = currentBets.values.fold<int>(
    0,
    (a, b) => a > b ? a : b,
  );

  final playersWithBetAmounts = betUpdate.playersWithRoles.map((player) {
    final updated = Map<String, dynamic>.from(player);
    final uid = updated[FS_KEY_PLAYER_USER_ID] as String?;
    if (uid != null) {
      updated[FS_KEY_BET_AMOUNT] = currentBets[uid] ?? 0;
    }
    return updated;
  }).toList();

  final gameId = state.activeGameId;
  final roundId = state.currentRoundId;

  if (gameId != null && roundId != null) {
    await DbGames.addToPot(gameId: gameId, roundId: roundId, amount: betAmount);

    await DbGames.updateRound(
      gameId: gameId,
      roundId: roundId,
      stage: gameStageToKey(state.stage),
      players: playersWithBetAmounts,
      tableCards: _tablePayload(
        controller._ref.read(tableCardProvider),
        state.revealedTableCards,
      ),
      turnIndex: state.currentTurnIndex,
      highestBet: newCurrentBet,
    );
  }

  controller.setViewState(
    state.copyWith(
      playersWithRoles: playersWithBetAmounts,
      currentRoundPlayersMeta: betUpdate.roundMeta,
      playerBets: currentBets,
      potAmount: newPot,
      currentBetAmount: newCurrentBet,
    ),
  );

  unawaited(
    _syncGamePlayerChips(controller, playerId, betUpdate.remainingChips),
  );
}

Future<void> handleBet(
  GameController controller,
  String playerId,
  int amount, {
  bool? init,
}) async {
  if (amount <= 0) return;

  final state = controller.viewState;
  var turnsLeft = state.turnsRemaining;

  final currentBets = {...state.playerBets};
  final previousBet = currentBets[playerId] ?? 0;
  final int currentHighBet = currentBets.values.fold<int>(
    0,
    (a, b) => a > b ? a : b,
  );

  int chipsThisAction;

  if (init == true) {
    final int targetTotalBet = amount;
    chipsThisAction = max(0, targetTotalBet - previousBet);
  } else {
    final int targetTotalBet = currentHighBet + amount;
    chipsThisAction = max(0, targetTotalBet - previousBet);
  }

  if (chipsThisAction <= 0) return;

  final betUpdate = _prepareBetUpdate(controller, playerId, chipsThisAction);
  if (betUpdate == null) return;

  final int betAmount = betUpdate.betAmount;

  currentBets[playerId] = previousBet + betAmount;

  final int newPot = state.potAmount + betAmount;
  final int newCurrentBet = currentBets.values.fold<int>(
    0,
    (a, b) => a > b ? a : b,
  );

  final bool didRaise = newCurrentBet > currentHighBet;
  if (didRaise) {
    final players = state.currentRoundPlayersMeta;
    final int activePlayers = players.where((player) {
      final hasFolded = player[FS_KEY_HAS_FOLDED];
      final chips = parseToInt(player[FS_KEY_CHIPS], fallback: 0);
      return !(hasFolded == true || hasFolded == 'true' || chips <= 0);
    }).length;
    turnsLeft = activePlayers;
  }

  final playersWithBetAmounts = betUpdate.playersWithRoles.map((player) {
    final updated = Map<String, dynamic>.from(player);
    final uid = updated[FS_KEY_PLAYER_USER_ID] as String?;
    if (uid != null) {
      updated[FS_KEY_BET_AMOUNT] = currentBets[uid] ?? 0;
    }
    return updated;
  }).toList();

  final gameId = state.activeGameId;
  final roundId = state.currentRoundId;

  final int highestBetToStore = newCurrentBet;

  if (gameId != null && roundId != null) {
    await DbGames.addToPot(gameId: gameId, roundId: roundId, amount: betAmount);
    await DbGames.updateRound(
      gameId: gameId,
      roundId: roundId,
      stage: gameStageToKey(state.stage),
      players: playersWithBetAmounts,
      tableCards: _tablePayload(
        controller._ref.read(tableCardProvider),
        state.revealedTableCards,
      ),
      turnIndex: state.currentTurnIndex,
      turnsLeft: turnsLeft,
      highestBet: highestBetToStore,
    );
  }

  controller.setViewState(
    state.copyWith(
      playersWithRoles: playersWithBetAmounts,
      currentRoundPlayersMeta: betUpdate.roundMeta,
      playerBets: currentBets,
      potAmount: newPot,
      currentBetAmount: newCurrentBet,
      turnsRemaining: turnsLeft,
    ),
  );

  unawaited(
    _syncGamePlayerChips(controller, playerId, betUpdate.remainingChips),
  );
}

/// Prepares a sanitized bet (clamped to available chips).
_BetUpdate? _prepareBetUpdate(
  GameController controller,
  String playerId,
  int requestedAmount,
) {
  final players = List<Map<String, dynamic>>.from(
    controller.viewState.playersWithRoles,
  );
  final meta = List<Map<String, dynamic>>.from(
    controller.viewState.currentRoundPlayersMeta,
  );

  final available = _chipsForPlayer(controller, playerId, players, meta);
  if (available == null || available <= 0) return null;

  final betAmount = min(requestedAmount, available);
  if (betAmount <= 0) return null;
  final remaining = available - betAmount;

  _assignChips(players, playerId, remaining, controller);
  _assignChips(meta, playerId, remaining, controller);

  return _BetUpdate(
    betAmount: betAmount,
    remainingChips: remaining,
    playersWithRoles: players,
    roundMeta: meta,
  );
}

/// Returns a player's chips from either players list or meta list.
int? _chipsForPlayer(
  GameController controller,
  String playerId,
  List<Map<String, dynamic>> players,
  List<Map<String, dynamic>> meta,
) {
  final fromPlayers = _chipsFromList(controller, players, playerId);
  if (fromPlayers != null) return fromPlayers;
  return _chipsFromList(controller, meta, playerId);
}

/// Helper to read chips from a generic player map list.
int? _chipsFromList(
  GameController controller,
  List<Map<String, dynamic>> list,
  String playerId,
) {
  for (final entry in list) {
    if ((entry[FS_KEY_PLAYER_USER_ID] as String?) == playerId) {
      return controller._asInt(entry[FS_KEY_CHIPS], fallback: 0);
    }
  }
  return null;
}

/// Writes a new chip count back into the provided list.
void _assignChips(
  List<Map<String, dynamic>> list,
  String playerId,
  int chips,
  GameController controller,
) {
  for (var i = 0; i < list.length; i++) {
    final entry = Map<String, dynamic>.from(list[i]);
    if ((entry[FS_KEY_PLAYER_USER_ID] as String?) == playerId) {
      entry[FS_KEY_CHIPS] = chips;
      list[i] = entry;
      break;
    }
  }
}

/// Mirrors chip changes back to the game root document.
Future<void> _syncGamePlayerChips(
  GameController controller,
  String playerId,
  int chips,
) async {
  final gameId = controller.viewState.activeGameId;
  if (gameId == null) return;

  final gameRef = FirebaseFirestore.instance
      .collection(FS_COL_GAMES)
      .doc(gameId);
  try {
    await gameRef.update({'$FS_KEY_PLAYERS.$playerId.$FS_KEY_CHIPS': chips});
    return;
  } catch (_) {
    // fall back below
  }

  try {
    final snap = await gameRef.get();
    final data = snap.data();
    if (data == null) return;
    final rawPlayers = data[FS_KEY_PLAYERS];
    if (rawPlayers is List) {
      bool updated = false;
      final updatedPlayers = <Map<String, dynamic>>[];
      for (final entry in rawPlayers) {
        if (entry is! Map) continue;
        final map = Map<String, dynamic>.from(entry.cast<String, dynamic>());
        if (map[FS_KEY_PLAYER_USER_ID] == playerId) {
          map[FS_KEY_CHIPS] = chips;
          updated = true;
        }
        updatedPlayers.add(map);
      }
      if (updated) {
        await gameRef.update({FS_KEY_PLAYERS: updatedPlayers});
      }
    }
  } catch (e) {
    debugPrint('Failed to sync player chips: $e');
  }
}

Future<void> handleFold(
  GameController controller,
  int turnIndex,
  context,
) async {
  await DbGames.foldPlayer(
    gameId: controller.viewState.activeGameId!,
    roundId: controller.viewState.currentRoundId!,
    turnIndex: turnIndex,
  );
  final players = controller.viewState.currentRoundPlayersMeta;
  if (players.isEmpty) return;

  final activePlayers = players.where((player) {
    final hasFolded = player[FS_KEY_HAS_FOLDED];
    return !(hasFolded == true || hasFolded == 'true');
  }).length;
  if (activePlayers <= 1) {
    controller.setViewState(
      controller.viewState.copyWith(stage: GameStage.river, turnsRemaining: 0),
    );
    await controller.handlePlayPressed(context);
    return;
  }
}

/// Immutable summary of a bet mutation.
class _BetUpdate {
  const _BetUpdate({
    required this.betAmount,
    required this.remainingChips,
    required this.playersWithRoles,
    required this.roundMeta,
  });

  final int betAmount;
  final int remainingChips;
  final List<Map<String, dynamic>> playersWithRoles;
  final List<Map<String, dynamic>> roundMeta;
}
