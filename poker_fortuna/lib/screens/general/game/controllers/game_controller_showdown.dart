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

  final Map<String, bool> autoMuckFlags =
      await _loadAutoMuckFlags(playersMeta);
  final List<Map<String, dynamic>> showdownResults = [];
  final List<Map<String, dynamic>> showdownPayload = [];
  for (final Map<String, dynamic> entry in playersMeta) {
    final String playerId = (entry[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    if (playerId.isEmpty) continue;

    final bool hasFolded = _playerHasFolded(entry);
    final Hand? solved = solvedHands[playerId];
    final bool isWinner = winnerIds.contains(playerId);
    final bool autoMuck = autoMuckFlags[playerId] ?? false;
    final bool shouldReveal = isWinner || (!autoMuck && !hasFolded);
    final List<PokerCard> visibleCards = shouldReveal && solved != null
        ? _solverCardsToPokerCards(solved.cards)
        : <PokerCard>[];

    final Map<String, dynamic> result = <String, dynamic>{
      'userId': playerId,
      'displayName': entry[FS_KEY_PLAYER_DISPLAY_NAME] ?? 'Player',
      'handName': hasFolded
          ? 'Folded'
          : (solved?.name ?? 'Hand unavailable'),
      'handDescription': hasFolded ? '' : (solved?.descr ?? ''),
      'isWinner': isWinner,
      'autoMuck': autoMuck,
      'showCards': visibleCards.isNotEmpty,
      'payout': payouts[playerId] ?? 0,
      'cards': visibleCards,
      'hasFolded': hasFolded,
    };
    showdownResults.add(result);
    showdownPayload.add({
      ...result,
      'cards': visibleCards.map((card) => card.toJson()).toList(),
    });
  }

  // Apply new state: pot is now empty, bets cleared.
  controller.setViewState(
    controller.viewState.copyWith(
      stage: GameStage.showdown,
      playersWithRoles: updatedPlayersWithRoles,
      currentRoundPlayersMeta: playersMeta,
      playerBets: const <String, int>{},
      showdownResults: showdownResults,
      solvedHands: solvedList,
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
    stage: gameStageToKey(GameStage.showdown),
    players: updatedPlayersWithRoles,
    tableCards: tablePayload,
    turnIndex: controller.viewState.currentTurnIndex,
    turnsLeft: controller.viewState.turnsRemaining,
    showdownResults: showdownPayload,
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

Future<Map<String, bool>> _loadAutoMuckFlags(
  List<Map<String, dynamic>> players,
) async {
  final Map<String, bool> flags = <String, bool>{};
  await Future.wait(players.map((player) async {
    final String playerId = (player[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    if (playerId.isEmpty) return;
    try {
      final value = await DbGames.getMucked(playerId);
      flags[playerId] = value;
    } catch (_) {
      flags[playerId] = false;
    }
  }));
  return flags;
}

List<PokerCard> _solverCardsToPokerCards(List<dynamic> solverCards) {
  return solverCards
      .map((card) => _solverStringToPokerCard(card.toString()))
      .toList();
}

PokerCard _solverStringToPokerCard(String value) {
  if (value.length < 2) {
    return PokerCard(rank: '?', suit: 'unknown');
  }
  final String suitKey = value.substring(value.length - 1).toLowerCase();
  final String rankKey = value.substring(0, value.length - 1).toUpperCase();

  final String suit = _solverSuitLookup[suitKey] ?? 'Unknown';
  final String rank = _solverRankLookup[rankKey] ?? rankKey;
  return PokerCard(rank: rank, suit: suit);
}

const Map<String, String> _solverRankLookup = <String, String>{
  'A': 'Ace',
  'K': 'King',
  'Q': 'Queen',
  'J': 'Jack',
  '10': '10',
  '9': '9',
  '8': '8',
  '7': '7',
  '6': '6',
  '5': '5',
  '4': '4',
  '3': '3',
  '2': '2',
};

const Map<String, String> _solverSuitLookup = <String, String>{
  's': 'Spades',
  'h': 'Hearts',
  'd': 'Diamonds',
  'c': 'Clubs',
};
