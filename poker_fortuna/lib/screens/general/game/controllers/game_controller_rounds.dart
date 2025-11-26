part of 'game_controller.dart';

Future<bool> startNewRound({
  required GameController controller,
  required BuildContext context,
  required ProviderUserProfile profile,
}) async {
  final activePlayers = await fetchActivePlayers(
    controller: controller,
    profile: profile,
    context: context,
  );
  final orderedPlayers = orderPlayersForRoundInternal(
    controller,
    activePlayers,
  );

  final cardsNeeded = orderedPlayers.length * 2 + 5;
  if (!_ensureDeckHasCards(controller, cardsNeeded, context)) {
    return false;
  }

  final smallBlind = await DbGames.getSmallBlind(
    controller.viewState.activeGameId.toString(),
  );
  final bigBlind = await DbGames.getBigBlind(
    controller.viewState.activeGameId.toString(),
  );

  final reusableRoundId = controller.viewState.currentRoundId;
  controller._clear();
  controller.setViewState(
    controller.viewState.copyWith(
      currentRoundPlayersMeta: orderedPlayers,
      currentRoundHands: {},
      hasDealt: true,
      revealedTableCards: 0,
      stage: GameStage.preflop,
      currentRoundId: () => reusableRoundId,
      turnsRemaining: orderedPlayers.length,
      bigBlindAmount: bigBlind,
      smallBlindAmount: smallBlind,
      showdownResults: const [],
    ),
  );

  // handleBet(controller, playerId, amount);

  final roundHands = _dealHoleCards(
    controller: controller,
    orderedPlayers: orderedPlayers,
    context: context,
  );
  if (roundHands == null) return false;

  controller.setViewState(
    controller.viewState.copyWith(currentRoundHands: roundHands),
  );
  controller._ref
      .read(playerHandProvider.notifier)
      .replaceWith(roundHands[profile.uid] ?? []);

  if (!_dealCommunityCards(controller)) return false;

  return true;
}

Future<void> persistRound({
  required GameController controller,
  required BuildContext context,
  required bool createNewRound,
  required ProviderUserProfile profile,
}) async {
  // Allow "empty" writes when we are intentionally creating a NEW pregame round.
  final creatingEmptyPregame =
      createNewRound && controller.viewState.stage == GameStage.pregame;

  final tableCards = List<PokerCard>.from(
    controller._ref.read(tableCardProvider),
  );
  final playerCards = List<PokerCard>.from(
    controller._ref.read(playerHandProvider),
  );

  // For normal updates (not pregame), skip if there's nothing to write
  if (!creatingEmptyPregame && tableCards.isEmpty && playerCards.isEmpty)
    return;

  controller.setViewState(controller.viewState.copyWith(isSavingRound: true));

  try {
    final gameId = await _ensureActiveGame(controller, profile);
    if (gameId == null) return;

    // BRAND-NEW EMPTY PREGAME ROUND (does not overwrite the finished river round)
    if (creatingEmptyPregame) {
      final roundId = await DbGames.addRound(
        gameId: gameId,
        roundNumber: controller.viewState.nextRoundNumber,
        stage: gameStageToKey(GameStage.pregame),
        players: const [], // no players payload yet
        tableCards: const [], // empty board
        dealerIndex: -1,
        smallBlindIndex: -1,
        bigBlindIndex: -1,
        potAmount: 0,
      );

      controller.setViewState(
        controller.viewState.copyWith(
          currentRoundId: () => roundId,
          lastSavedRoundId: () => roundId,
          nextRoundNumber: controller.viewState.nextRoundNumber + 1,
          currentTurnIndex: -1,
          turnsRemaining: 0,
          currentRoundPlayersMeta: const [],
          currentRoundHands: const {},
          showdownResults: const [],
        ),
      );

      // Snackbar.show(
      //   SnackbarDisplayType.SB_SUCCESS,
      //   'Opened pregame for next round.',
      //   context,
      // );
      return;
    }

    // ------- Normal (non-pregame) create/update flow below -------

    final payload = _buildPlayersPayload(
      controller: controller,
      profile: profile,
      playerCards: playerCards,
    );
    final tablePayload = _tablePayload(
      tableCards,
      controller.viewState.revealedTableCards,
    );

    if (payload.players.isEmpty) {
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Cannot assign roles without players.',
        context,
      );
      return;
    }

    final roleInfo = _roleInfo(
      controller: controller,
      playerCount: payload.players.length,
    );
    final startIndex = _nextActiveIndex(payload.meta, roleInfo.smallBlindIndex);
    final activeTurnCount = payload.players.where((p) {
      final f = p[FS_KEY_HAS_FOLDED];
      final chips = parseToInt(p[FS_KEY_CHIPS], fallback: 0);
      return !(f == true || f == 'true' || chips <= 0);
    }).length;

    final stageString = gameStageToKey(controller.viewState.stage);
    final int highestBetForDoc = payload.players
        .map((p) => parseToInt(p[FS_KEY_BET_AMOUNT], fallback: 0))
        .fold<int>(0, (a, b) => a > b ? a : b);

    if (createNewRound || controller.viewState.currentRoundId == null) {
      final roundId = await DbGames.addRound(
        gameId: gameId,
        roundNumber: controller.viewState.nextRoundNumber,
        stage: stageString,
        players: payload.players,
        tableCards: tablePayload,
        dealerIndex: roleInfo.dealerIndex,
        smallBlindIndex: roleInfo.smallBlindIndex,
        bigBlindIndex: roleInfo.bigBlindIndex,
        potAmount: 0,
      );
      controller.setViewState(
        controller.viewState.copyWith(
          currentRoundId: () => roundId,
          lastSavedRoundId: () => roundId,
          nextRoundNumber: controller.viewState.nextRoundNumber + 1,
          turnsRemaining: activeTurnCount,
        ),
      );
      // Snackbar.show(
      //   SnackbarDisplayType.SB_SUCCESS,
      //   'Started round ${controller.viewState.nextRoundNumber - 1} for game $gameId.',
      //   context,
      // );
    } else {
      await DbGames.updateRound(
        gameId: gameId,
        roundId: controller.viewState.currentRoundId!,
        stage: stageString,
        players: payload.players,
        tableCards: tablePayload,
        dealerIndex: roleInfo.dealerIndex,
        smallBlindIndex: roleInfo.smallBlindIndex,
        bigBlindIndex: roleInfo.bigBlindIndex,
        turnIndex: startIndex,
        turnsLeft: activeTurnCount,
        highestBet: highestBetForDoc,
      );
      await DbGames.nextPlayerTurn(
        gameId: gameId,
        roundId: controller.viewState.currentRoundId!,
        nextTurnIndex: startIndex,
        turnsLeft: activeTurnCount,
      );
      controller.setViewState(
        controller.viewState.copyWith(
          lastSavedRoundId: () => controller.viewState.currentRoundId,
        ),
      );
      // Snackbar.show(
      //   SnackbarDisplayType.SB_INFO,
      //   'Updated round ${controller.viewState.nextRoundNumber - 1} to stage ${gameStageToDisplay(controller.viewState.stage)}.',
      //   context,
      // );
    }

    controller.setViewState(
      controller.viewState.copyWith(
        currentRoundPlayersMeta: payload.meta,
        currentRoundHands: payload.roundHands,
        currentTurnIndex: startIndex,
        turnsRemaining: activeTurnCount,
        showdownResults: const [],
        currentBetAmount: highestBetForDoc,
      ),
    );

    if (stageString == 'preflop') {
      final smallBlindId = await DbGames.getRoundPlayerIdFromIndex(
        gameId,
        controller.viewState.currentRoundId!,
        roleInfo.smallBlindIndex,
      );

      final bigBlindId = await DbGames.getRoundPlayerIdFromIndex(
        gameId,
        controller.viewState.currentRoundId!,
        roleInfo.bigBlindIndex,
      );
      if (smallBlindId != null) {
        await handleBet(
          controller,
          smallBlindId,
          controller.viewState.smallBlindAmount,
          init: true,
        );
      }
      if (bigBlindId != null) {
        await handleBet(
          controller,
          bigBlindId,
          controller.viewState.bigBlindAmount,
          init: true,
        );
      }
    }

    // final playersMeta = controller.viewState.currentRoundPlayersMeta;
    // final currentIndex = controller.viewState.currentTurnIndex;
    // final shouldAdvance =
    //     currentIndex >= 0 &&
    //     currentIndex < playersMeta.length &&
    //     _playerHasFolded(playersMeta[currentIndex]);
    // if (shouldAdvance) {
    //   unawaited(advanceTurn(controller, context));
    // }
  } catch (e) {
    Snackbar.show(
      SnackbarDisplayType.SB_ERROR,
      'Could not save round: $e',
      context,
    );
  } finally {
    controller.setViewState(
      controller.viewState.copyWith(isSavingRound: false),
    );
  }
}

Future<void> advanceTurn(
  GameController controller,
  BuildContext context,
) async {
  if (controller.viewState.stage == GameStage.pregame &&
      !controller.viewState.hasDealt) {
    return;
  }
  final players = controller.viewState.currentRoundPlayersMeta;
  if (players.isEmpty) return;

  final activePlayers = players.where((player) {
    final hasFolded = player[FS_KEY_HAS_FOLDED];
    // if theyre all in (out of chips), skip them as well
    return !(hasFolded == true ||
        hasFolded == 'true' ||
        (parseToInt(player[FS_KEY_CHIPS], fallback: 0) <= 0));
  }).length;
  if (activePlayers <= 1) {
    controller.setViewState(
      controller.viewState.copyWith(stage: GameStage.river, turnsRemaining: 0),
    );
    await controller.handlePlayPressed(context);
    return;
  }

  final gameId = controller.viewState.activeGameId;
  final roundId = controller.viewState.currentRoundId;
  if (gameId == null || roundId == null) return;

  final currentIndex = controller.viewState.currentTurnIndex;
  final base = currentIndex >= 0 ? currentIndex : -1;
  int candidate = base;
  int steps = 0;
  while (steps < players.length) {
    candidate = (candidate + 1) % players.length;
    final f = players[candidate][FS_KEY_HAS_FOLDED];
    //skip if theyre out of chips as well
    if (!(f == true ||
        f == 'true' ||
        (parseToInt(players[candidate][FS_KEY_CHIPS]) <= 0)))
      break;
    steps++;
  }

  final nextIndex = candidate;

  final remainingTurns = _calculateTurnsRemaining(
    players.length,
    controller.viewState.turnsRemaining,
  );

  controller.setViewState(
    controller.viewState.copyWith(
      currentTurnIndex: nextIndex,
      turnsRemaining: remainingTurns,
    ),
  );

  if (remainingTurns <= 0) {
    await controller.handlePlayPressed(context);
    return;
  }

  await DbGames.nextPlayerTurn(
    gameId: gameId,
    roundId: roundId,
    nextTurnIndex: nextIndex,
    turnsLeft: controller.viewState.turnsRemaining,
  );
}

int _nextActiveIndex(List<Map<String, dynamic>> players, int startIndex) {
  if (players.isEmpty || startIndex < 0) return -1;

  var idx = startIndex;
  for (var i = 0; i < players.length; i++) {
    final f = players[idx][FS_KEY_HAS_FOLDED];
    final isFolded = f == true || f == 'true';
    final chips = parseToInt(players[idx][FS_KEY_CHIPS], fallback: 0);
    if (!isFolded && chips > 0) return idx;
    idx = (idx + 1) % players.length;
  }
  return -1;
}

int _calculateTurnsRemaining(int playerCount, int currentRemaining) {
  if (playerCount <= 0) return 0;
  if (currentRemaining <= 0) return 0;
  final next = currentRemaining - 1;
  return next < 0 ? 0 : next;
}

/// Makes sure enough cards remain in the deck to deal the next round.
bool _ensureDeckHasCards(
  GameController controller,
  int cardsNeeded,
  BuildContext context,
) {
  var deckCount = controller._ref.read(cardsProvider).length;
  if (deckCount >= cardsNeeded) return true;

  Snackbar.show(
    SnackbarDisplayType.SB_INFO,
    'Reshuffling: not enough cards to deal a new hand.',
    context,
  );
  controller._ref.read(cardsProvider.notifier).resetDeck();
  deckCount = controller._ref.read(cardsProvider).length;
  if (deckCount < cardsNeeded) {
    Snackbar.show(
      SnackbarDisplayType.SB_ERROR,
      'Still not enough cards to deal. Try again soon.',
      context,
    );
    return false;
  }
  return true;
}

/// Deals two cards to every player, returning all hands or null on failure.
Map<String, List<PokerCard>>? _dealHoleCards({
  required GameController controller,
  required List<Map<String, dynamic>> orderedPlayers,
  required BuildContext context,
}) {
  final roundHands = <String, List<PokerCard>>{};
  for (final player in orderedPlayers) {
    final uid = (player[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    if (uid.isEmpty) continue;
    final cards = <PokerCard>[];
    for (var i = 0; i < 2; i++) {
      final card = controller._takeRandomCard();
      if (card == null) {
        Snackbar.show(
          SnackbarDisplayType.SB_ERROR,
          'Deck ran out of cards while dealing.',
          context,
        );
        return null;
      }
      cards.add(card);
    }
    roundHands[uid] = cards;
  }
  return roundHands;
}

/// Draws five face-down community cards up front.
bool _dealCommunityCards(GameController controller) {
  for (var i = 0; i < 5; i++) {
    final card = controller._takeRandomCard();
    if (card == null) return false;
    controller._ref.read(tableCardProvider.notifier).addCard(card);
  }
  return true;
}

/// Creates a game document if we do not already track one.
Future<String?> _ensureActiveGame(
  GameController controller,
  ProviderUserProfile profile,
) async {
  var gameId = controller.viewState.activeGameId;
  if (gameId != null) return gameId;

  final createdGameId = await DbGames.createGame(profile: profile);
  controller._listenToRound(createdGameId);
  await controller._listenToGame(createdGameId);
  controller.setViewState(
    controller.viewState.copyWith(
      activeGameId: () => createdGameId,
      gameOwnerId: () => profile.uid,
    ),
  );
  return createdGameId;
}

/// Builds the players payload (meta + serialized cards) for Firestore.
_PlayersPayload _buildPlayersPayload({
  required GameController controller,
  required ProviderUserProfile profile,
  required List<PokerCard> playerCards,
}) {
  final roundHands = Map<String, List<PokerCard>>.from(
    controller.viewState.currentRoundHands,
  );
  roundHands[profile.uid] = List<PokerCard>.from(playerCards);

  final hasProfileMeta = controller.viewState.currentRoundPlayersMeta.any(
    (p) => p[FS_KEY_PLAYER_USER_ID] == profile.uid,
  );
  final meta = hasProfileMeta
      ? List<Map<String, dynamic>>.from(
          controller.viewState.currentRoundPlayersMeta,
        )
      : [
          ...controller.viewState.currentRoundPlayersMeta,
          {
            FS_KEY_PLAYER_USER_ID: profile.uid,
            FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
            FS_KEY_CHIPS: 0,
            FS_KEY_HAS_FOLDED: false,
          },
        ];

  // Current chip counts.
  final chipsLookup = <String, int>{};
  for (final entry in meta) {
    final uid = (entry[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    if (uid.isEmpty) continue;
    chipsLookup[uid] = parseToInt(entry[FS_KEY_CHIPS], fallback: 0);
  }

  // 🔹 Build a bet lookup that preserves the running total:
  //    - start with what's in state.playerBets (running totals)
  //    - fall back to any existing FS_KEY_BET_AMOUNT on meta if needed
  final betLookup = <String, int>{};
  betLookup.addAll(controller.viewState.playerBets);
  for (final entry in meta) {
    final uid = (entry[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    if (uid.isEmpty) continue;
    if (!betLookup.containsKey(uid)) {
      betLookup[uid] = parseToInt(entry[FS_KEY_BET_AMOUNT], fallback: 0);
    }
  }

  final seen = <String>{};
  final playersPayload = <Map<String, dynamic>>[];

  for (final entry in meta) {
    final uid = (entry[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    if (uid.isEmpty || !seen.add(uid)) continue;

    final cards = roundHands[uid] ?? <PokerCard>[];
    final foldedRaw = entry[FS_KEY_HAS_FOLDED];
    final hasFolded = foldedRaw == true || foldedRaw == 'true';

    playersPayload.add({
      FS_KEY_PLAYER_USER_ID: uid,
      FS_KEY_PLAYER_DISPLAY_NAME: entry[FS_KEY_PLAYER_DISPLAY_NAME] ?? '',
      FS_KEY_BET_AMOUNT: betLookup[uid] ?? 0,
      FS_KEY_CHIPS: chipsLookup[uid] ?? 0,
      FS_KEY_PLAYER_CARDS: cards.map((c) => c.toJson()).toList(),
      FS_KEY_HAS_FOLDED: hasFolded,
    });
  }

  for (final entry in roundHands.entries) {
    if (seen.contains(entry.key)) continue;
    playersPayload.add({
      FS_KEY_PLAYER_USER_ID: entry.key,
      FS_KEY_PLAYER_DISPLAY_NAME: entry.key == profile.uid
          ? profile.wholeName
          : '',
      FS_KEY_BET_AMOUNT: betLookup[entry.key] ?? 0,
      FS_KEY_CHIPS: chipsLookup[entry.key] ?? 0,
      FS_KEY_PLAYER_CARDS: entry.value.map((c) => c.toJson()).toList(),
      FS_KEY_HAS_FOLDED: false,
    });
  }

  return _PlayersPayload(
    meta: meta,
    players: playersPayload,
    roundHands: roundHands,
  );
}

/// Serializes table cards and flags which ones are revealed.
List<Map<String, dynamic>> _tablePayload(
  List<PokerCard> cards,
  int revealedCount,
) {
  return cards.asMap().entries.map((entry) {
    final card = entry.value;
    return {...card.toJson(), FS_KEY_CARD_REVEALED: entry.key < revealedCount};
  }).toList();
}

/// Calculates dealer / blind indexes for the next round.
_RoleInfo _roleInfo({
  required GameController controller,
  required int playerCount,
}) {
  final nextRoundNumber = controller.viewState.nextRoundNumber;
  final hasExistingRound = controller.viewState.currentRoundId != null;
  final effectiveRoundNumber = hasExistingRound && nextRoundNumber > 1
      ? nextRoundNumber - 1
      : (nextRoundNumber <= 0 ? 1 : nextRoundNumber);

  final dealerIndex = (effectiveRoundNumber - 1) % playerCount;
  final twoPlayerTable = playerCount == 2;
  final smallBlindIndex = playerCount >= 2
      ? (twoPlayerTable ? dealerIndex : effectiveRoundNumber % playerCount)
      : -1;
  final bigBlindIndex = playerCount >= 2
      ? (twoPlayerTable
            ? (dealerIndex + 1) % playerCount
            : playerCount >= 3
            ? (effectiveRoundNumber + 1) % playerCount
            : effectiveRoundNumber % playerCount)
      : -1;

  return _RoleInfo(
    dealerIndex: dealerIndex,
    smallBlindIndex: smallBlindIndex,
    bigBlindIndex: bigBlindIndex,
  );
}

class _PlayersPayload {
  const _PlayersPayload({
    required this.meta,
    required this.players,
    required this.roundHands,
  });

  final List<Map<String, dynamic>> meta;
  final List<Map<String, dynamic>> players;
  final Map<String, List<PokerCard>> roundHands;
}

class _RoleInfo {
  const _RoleInfo({
    required this.dealerIndex,
    required this.smallBlindIndex,
    required this.bigBlindIndex,
  });

  final int dealerIndex;
  final int smallBlindIndex;
  final int bigBlindIndex;
}
