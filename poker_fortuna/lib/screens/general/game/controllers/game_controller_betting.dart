part of 'game_controller.dart';

/// Top-level bet handler used by the UI.
Future<_BetUpdate?> handleBet(
  GameController controller,
  String playerId,
  int amount, {
  bool? init,
  bool? call,
  bool applyState = true,
}) async {
  if (call == null) {
    if (amount <= 0) return null;
  }
  var turnsLeft =  controller.viewState.turnsRemaining;

  int currentHighBet =
      await DbGames.getHighestBet(
        controller.viewState.activeGameId!,
        controller.viewState.currentRoundId!,
      ) ??
      0;

  final currentBets = {...controller.viewState.playerBets};
  final previousBet = currentBets[playerId] ?? 0;

  int chipsThisAction;

  if (init == true) {
    final targetTotalBet = amount;
    chipsThisAction = max(0, targetTotalBet - previousBet);
  } else {
    final targetTotalBet = currentHighBet + amount;
    chipsThisAction = max(0, targetTotalBet - previousBet);
  }

  if (chipsThisAction <= 0 && call != true) return null;

  final preparedBet = _prepareBetUpdate(controller, playerId, chipsThisAction);
  if (preparedBet == null) return null;

  final betAmount = preparedBet.betAmount;

  currentBets[playerId] = previousBet + betAmount;

  final newPot = controller.viewState.potAmount + betAmount;
  final newCurrentBet = currentBets.values.fold(0, (a, b) => a > b ? a : b);

  final playersWithBetAmounts = preparedBet.playersWithRoles.map((player) {
    final updated = Map<String, dynamic>.from(player);
    final uid = updated[FS_KEY_PLAYER_USER_ID] as String?;
    if (uid != null) {
      updated[FS_KEY_BET_AMOUNT] = currentBets[uid] ?? 0;
    }
    return updated;
  }).toList();

  final gameId = controller.viewState.activeGameId;
  final roundId = controller.viewState.currentRoundId;

  var highestBetToStore = currentHighBet;
  if (highestBetToStore < newCurrentBet) {
    highestBetToStore = newCurrentBet;
  }
  if(call == null){
    turnsLeft = controller.viewState.playersWithRoles.length;
  }

  if (gameId != null && roundId != null) {
    await DbGames.addToPot(gameId: gameId, roundId: roundId, amount: betAmount);
    await DbGames.updateRound(
      gameId: gameId,
      roundId: roundId,
      stage: gameStageToKey(controller.viewState.stage),
      players: playersWithBetAmounts,
      tableCards: _tablePayload(
        controller._ref.read(tableCardProvider),
        controller.viewState.revealedTableCards,
      ),
      turnIndex: controller.viewState.currentTurnIndex,
      turnsLeft: turnsLeft,
      highestBet: highestBetToStore,
    );
  }

  final betState = _BetUpdate(
    betAmount: betAmount,
    remainingChips: preparedBet.remainingChips,
    playersWithRoles: playersWithBetAmounts,
    roundMeta: preparedBet.roundMeta,
    playerBets: currentBets,
    potAmount: newPot,
    currentBetAmount: newCurrentBet,
  );

  if (applyState) {
    _applyBetUpdate(controller, betState);
  }

  unawaited(
    _syncGamePlayerChips(controller, playerId, preparedBet.remainingChips),
  );

  return betState;
}

/// Prepares a sanitized bet (clamped to available chips).
_PreparedBet? _prepareBetUpdate(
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

  return _PreparedBet(
    betAmount: betAmount,
    remainingChips: remaining,
    playersWithRoles: players,
    roundMeta: meta,
  );
}

void _applyBetUpdate(GameController controller, _BetUpdate update) {
  controller.setViewState(
    controller.viewState.copyWith(
      playersWithRoles: update.playersWithRoles,
      currentRoundPlayersMeta: update.roundMeta,
      playerBets: update.playerBets,
      potAmount: update.potAmount,
      currentBetAmount: update.currentBetAmount,
    ),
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

Future<bool> handleFold(GameController controller, int turnIndex) async {
  await DbGames.foldPlayer(
    gameId: controller.viewState.activeGameId!,
    roundId: controller.viewState.currentRoundId!,
    turnIndex: turnIndex,
  );

  final updatedMeta = List<Map<String, dynamic>>.from(
    controller.viewState.currentRoundPlayersMeta,
  );

  String? foldedPlayerId;
  if (turnIndex >= 0 && turnIndex < updatedMeta.length) {
    final entry = Map<String, dynamic>.from(updatedMeta[turnIndex]);
    entry[FS_KEY_HAS_FOLDED] = true;
    foldedPlayerId = entry[FS_KEY_PLAYER_USER_ID] as String?;
    updatedMeta[turnIndex] = entry;
  }

  final updatedPlayersWithRoles = controller.viewState.playersWithRoles
      .map((player) {
        final map = Map<String, dynamic>.from(player);
        if (foldedPlayerId != null &&
            map[FS_KEY_PLAYER_USER_ID] == foldedPlayerId) {
          map[FS_KEY_HAS_FOLDED] = true;
        }
        return map;
      })
      .toList();

  controller.setViewState(
    controller.viewState.copyWith(
      currentRoundPlayersMeta: updatedMeta,
      playersWithRoles: updatedPlayersWithRoles,
    ),
  );

  return _activePlayersRemaining(updatedMeta) <= 1;
}

/// Immutable summary of a bet mutation.
class _BetUpdate {
  const _BetUpdate({
    required this.betAmount,
    required this.remainingChips,
    required this.playersWithRoles,
    required this.roundMeta,
    required this.playerBets,
    required this.potAmount,
    required this.currentBetAmount,
  });

  final int betAmount;
  final int remainingChips;
  final List<Map<String, dynamic>> playersWithRoles;
  final List<Map<String, dynamic>> roundMeta;
  final Map<String, int> playerBets;
  final int potAmount;
  final int currentBetAmount;
}

class _PreparedBet {
  const _PreparedBet({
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
