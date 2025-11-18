part of 'game_controller.dart';

// Uses poker_solver to determine winners and award the pot.
// Keeps changes minimal and uses simple control flow.
Future<void> showdown({required GameController controller}) async {
  final String? gameId = controller.viewState.activeGameId;
  final String? roundId = controller.viewState.currentRoundId;
  if (gameId == null || roundId == null) {
    return;
  }

  // Get community (table) cards and ensure there are 5.
  final List<PokerCard> tableCards = List<PokerCard>.from(
    controller._ref.read(tableCardProvider),
  );
  final List<PokerCard> communityCards = tableCards.take(5).toList();
  if (communityCards.length < 5) {
    return;
  }

  // Convert community cards to solver format.
  final List<String> communityStrings = <String>[];
  for (final PokerCard card in communityCards) {
    final String converted = _cardToSolverString(card);
    communityStrings.add(converted);
  }

  // Copy player metadata and round hands from state.
  final List<Map<String, dynamic>> playersMeta = controller
      .viewState
      .currentRoundPlayersMeta
      .map((dynamic entry) => Map<String, dynamic>.from(entry))
      .toList();
  final Map<String, List<PokerCard>> roundHands =
      controller.viewState.currentRoundHands;

  // PokerCard _solverStringToPokerCard(String str) {
  //   if (str.length < 2) return PokerCard(rank: 'A', suit: 'spades'); // fallback
  //   final rankChar = str[0].toUpperCase();
  //   final suitChar = str[1].toLowerCase();
  //   final suitMap = {
  //     's': 'spades',
  //     'h': 'hearts',
  //     'd': 'diamonds',
  //     'c': 'clubs',
  //   };
  //   final rankMap = {
  //     '2': '2',
  //     '3': '3',
  //     '4': '4',
  //     '5': '5',
  //     '6': '6',
  //     '7': '7',
  //     '8': '8',
  //     '9': '9',
  //     'T': '10',
  //     'J': 'jack',
  //     'Q': 'queen',
  //     'K': 'king',
  //     'A': 'ace',
  //   };
  //   return PokerCard(
  //     rank: rankMap[rankChar] ?? 'A',
  //     suit: suitMap[suitChar] ?? 'spades',
  //   );
  // }

  // Build solved hands for all players who have not folded.
  final Map<String, Hand> solvedHands = <String, Hand>{};
  for (final Map<String, dynamic> player in playersMeta) {
    final String playerId = (player[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    // Skip folded players.
    if (_playerHasFolded(player)) {
      continue;
    }
    final List<PokerCard>? cards = roundHands[playerId];
    if (cards == null || cards.length < 2) {
      continue;
    }

    // Build full 7-card list: 2 hole + 5 community.
    final List<String> converted = <String>[];
    final String c1 = _cardToSolverString(cards[0]);
    final String c2 = _cardToSolverString(cards[1]);
    if (c1.isEmpty || c2.isEmpty) {
      continue;
    }
    converted.add(c1);
    converted.add(c2);
    converted.addAll(communityStrings);

    final Hand solved = Hand.solveHand(converted);

    // if (solved.cards.isEmpty) {
    //   solved.cards = converted.map((s) => _solverStringToPokerCard(s)).toList();
    // }

    solvedHands[playerId] = solved;
  }

  // If no valid hands, nothing to do.
  if (solvedHands.isEmpty) {
    return;
  }

  // Determine winners using poker_solver.
  final List<Hand> solvedList = solvedHands.values.toList();
  final List<Hand> winnerHands = Hand.winners(solvedList);

  // Map winner Hand objects back to player IDs.
  final List<String> winnerIds = <String>[];
  for (final Hand winnerHand in winnerHands) {
    for (final MapEntry<String, Hand> entry in solvedHands.entries) {
      if (identical(entry.value, winnerHand)) {
        final String winnerId = entry.key;
        if (!winnerIds.contains(winnerId)) {
          winnerIds.add(winnerId);
        }
      }
    }
  }

  // Calculate how much each winner gets from the pot.
  final int potAmount = controller.viewState.potAmount;
  final Map<String, int> payouts = _calculatePayouts(potAmount, winnerIds);

  // Update chips on playersWithRoles.
  final List<Map<String, dynamic>> updatedPlayersWithRoles = controller
      .viewState
      .playersWithRoles
      .map((dynamic player) => Map<String, dynamic>.from(player))
      .toList();

  for (final Map<String, dynamic> entry in updatedPlayersWithRoles) {
    final String playerId = (entry[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    if (playerId.isEmpty) {
      continue;
    }

    final int chips = parseToInt(entry[FS_KEY_CHIPS], fallback: 0);
    final int winnings = payouts[playerId] ?? 0;

    entry[FS_KEY_CHIPS] = chips + winnings;
    entry[FS_KEY_BET_AMOUNT] = 0; // Clear bets after showdown.
  }

  // Also update chips in currentRoundPlayersMeta.
  for (final Map<String, dynamic> entry in playersMeta) {
    final String playerId = (entry[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    if (playerId.isEmpty) {
      continue;
    }

    final int chips = parseToInt(entry[FS_KEY_CHIPS], fallback: 0);
    final int winnings = payouts[playerId] ?? 0;

    entry[FS_KEY_CHIPS] = chips + winnings;
  }

  // Apply new state: pot is now empty, bets cleared.
  controller.setViewState(
    controller.viewState.copyWith(
      playersWithRoles: updatedPlayersWithRoles,
      currentRoundPlayersMeta: playersMeta,
      potAmount: 0,
      playerBets: const <String, int>{},
      currentBetAmount: 0,
    ),
  );

  // Prepare table payload (reuse existing helper).
  final List<Map<String, dynamic>> tablePayload = _tablePayload(
    tableCards,
    controller.viewState.revealedTableCards,
  );

  // Sync round document with updated chips and pot.
  await DbGames.updateRound(
    gameId: gameId,
    roundId: roundId,
    stage: gameStageToKey(controller.viewState.stage),
    players: updatedPlayersWithRoles,
    tableCards: tablePayload,
    potAmount: 0,
    highestBet: 0,
    turnIndex: controller.viewState.currentTurnIndex,
    turnsLeft: controller.viewState.turnsRemaining,
  );

  // Sync per-player chip totals to other locations.
  for (final MapEntry<String, int> entry in payouts.entries) {
    final String playerId = entry.key;

    final Map<String, dynamic> playerData = playersMeta.firstWhere(
      (Map<String, dynamic> element) =>
          element[FS_KEY_PLAYER_USER_ID] == playerId,
      orElse: () => <String, dynamic>{},
    );

    if (playerData.isEmpty) {
      continue;
    }

    final int chips = parseToInt(playerData[FS_KEY_CHIPS], fallback: 0);
    unawaited(_syncGamePlayerChips(controller, playerId, chips));
  }
}

// Simple payout helper: split pot among winners, remainder to first.
Map<String, int> _calculatePayouts(int potAmount, List<String> winnerIds) {
  final Map<String, int> payouts = <String, int>{};

  if (potAmount <= 0 || winnerIds.isEmpty) {
    return payouts;
  }

  final int count = winnerIds.length;
  final int share = potAmount ~/ count;
  int remainder = potAmount % count;

  for (final String winnerId in winnerIds) {
    int amount = share;
    if (remainder > 0) {
      amount = amount + 1;
      remainder = remainder - 1;
    }
    payouts[winnerId] = amount;
  }

  return payouts;
}

// Returns true if this player has folded.
bool _playerHasFolded(Map<String, dynamic> player) {
  final dynamic foldedRaw = player[FS_KEY_HAS_FOLDED];
  return foldedRaw == true || foldedRaw == 'true';
}

// Convert internal PokerCard into the string format expected by poker_solver.
String _cardToSolverString(PokerCard card) {
  final String rankKey = card.rank.trim().toLowerCase();
  final String suitKey = card.suit.trim().toLowerCase();

  final String? rank = _rankLookup[rankKey];
  final String? suit = _suitLookup[suitKey];

  if (rank == null || suit == null) {
    return '';
  }

  return '$rank$suit';
}

// Rank and suit lookup tables for card conversion.
const Map<String, String> _rankLookup = <String, String>{
  '2': '2',
  '3': '3',
  '4': '4',
  '5': '5',
  '6': '6',
  '7': '7',
  '8': '8',
  '9': '9',
  '10': 'T',
  'ten': 'T',
  't': 'T',
  'jack': 'J',
  'j': 'J',
  'queen': 'Q',
  'q': 'Q',
  'king': 'K',
  'k': 'K',
  'ace': 'A',
  'a': 'A',
};

const Map<String, String> _suitLookup = <String, String>{
  'spades': 's',
  's': 's',
  'hearts': 'h',
  'h': 'h',
  'diamonds': 'd',
  'd': 'd',
  'clubs': 'c',
  'c': 'c',
};
