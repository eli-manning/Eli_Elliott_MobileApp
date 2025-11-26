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

  // Auto-reassign owner if they are out of chips.
  final ownerId = controller.viewState.gameOwnerId;
  if (ownerId != null) {
    final ownerEntry = activePlayers.firstWhere(
      (p) => p[FS_KEY_PLAYER_USER_ID] == ownerId,
      orElse: () => {},
    );
    final ownerChips = parseToInt(ownerEntry[FS_KEY_CHIPS], fallback: 0);
    if (ownerChips <= 0) {
      final replacement = activePlayers.firstWhere(
        (p) =>
            p[FS_KEY_PLAYER_USER_ID] != ownerId &&
            parseToInt(p[FS_KEY_CHIPS], fallback: 0) > 0,
        orElse: () => {},
      );
      final newOwnerId = (replacement[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
      if (newOwnerId.isNotEmpty) {
        final gameId = controller.viewState.activeGameId;
        if (gameId != null) {
          await FirebaseFirestore.instance
              .collection(FS_COL_GAMES)
              .doc(gameId)
              .update({
                FS_KEY_OWNER: newOwnerId,
                FS_KEY_CREATED_BY: newOwnerId,
              });
        }
        controller.setViewState(
          controller.viewState.copyWith(gameOwnerId: () => newOwnerId),
        );
      }
    }
  }

  final eligiblePlayers = activePlayers.where((p) {
    final isActive = p[FS_KEY_PLAYER_ACTIVE] != false;
    final chips = parseToInt(p[FS_KEY_CHIPS], fallback: 0);
    return isActive && chips > 0;
  }).toList();

  final orderedPlayers = orderPlayersForRoundInternal(
    controller,
    eligiblePlayers,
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

  // Actionable players = in hand AND have chips > 0
  final actionableCount = orderedPlayers
      .where((p) => parseToInt(p[FS_KEY_CHIPS], fallback: 0) > 0)
      .length;

  controller.setViewState(
    controller.viewState.copyWith(
      currentRoundPlayersMeta: orderedPlayers,
      currentRoundHands: {},
      hasDealt: true,
      revealedTableCards: 0,
      stage: GameStage.preflop,
      currentRoundId: () => reusableRoundId,
      // Total actions available this street. Each action will decrement this once.
      turnsRemaining: actionableCount,
      bigBlindAmount: bigBlind,
      smallBlindAmount: smallBlind,
      showdownResults: const [],
    ),
  );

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
  if (!creatingEmptyPregame && tableCards.isEmpty && playerCards.isEmpty) {
    return;
  }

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
    final rawStartIndex =
        _nextActiveIndex(payload.meta, roleInfo.smallBlindIndex);
    final startIndex = rawStartIndex >= 0 ? rawStartIndex : 0;

    // Actionable players = not folded AND chips > 0
    final actionableCount = payload.players.where((p) {
      final f = p[FS_KEY_HAS_FOLDED];
      final hasFolded = f == true || f == 'true';
      final chips = parseToInt(p[FS_KEY_CHIPS], fallback: 0);
      return !hasFolded && chips > 0;
    }).length;

    final stageString = gameStageToKey(controller.viewState.stage);
    final int highestBetForDoc = payload.players
        .map((p) => parseToInt(p[FS_KEY_BET_AMOUNT], fallback: 0))
        .fold<int>(0, (a, b) => a > b ? a : b);

    if (createNewRound || controller.viewState.currentRoundId == null) {
      // New round: initialize turnsRemaining from actionable players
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
          turnsRemaining: actionableCount,
        ),
      );
    } else {
      // Existing round, new street (preflop -> flop -> turn -> river):
      // start a fresh betting loop for this street based on actionable players.
      final turnsLeftForStage = actionableCount > 0 ? actionableCount : 0;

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
        turnsLeft: turnsLeftForStage,
        highestBet: highestBetForDoc,
      );
      await DbGames.nextPlayerTurn(
        gameId: gameId,
        roundId: controller.viewState.currentRoundId!,
        nextTurnIndex: startIndex,
        turnsLeft: turnsLeftForStage,
      );
      controller.setViewState(
        controller.viewState.copyWith(
          lastSavedRoundId: () => controller.viewState.currentRoundId,
          turnsRemaining: turnsLeftForStage,
        ),
      );
    }

    // Sync local meta/hands/currentTurnIndex. Do NOT overwrite turnsRemaining here;
    // it is already set correctly above.
    controller.setViewState(
      controller.viewState.copyWith(
        currentRoundPlayersMeta: payload.meta,
        currentRoundHands: payload.roundHands,
        currentTurnIndex: startIndex,
        showdownResults: const [],
        currentBetAmount: highestBetForDoc,
      ),
    );

    // Auto-post blinds on preflop.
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

/// TURN / BETTING ROUND LOGIC  (READ BEFORE CHANGING)
///
/// Each seat has:
/// - hasFolded: true if the player folded and is out of the hand.
/// - chips: remaining stack (>= 0). chips == 0 implies all-in but still in hand.
///
/// Definitions:
///   inHand(player)   := !hasFolded
///   canAct(player)   := !hasFolded && player.chips > 0
///
/// Rules:
/// - All-in players stay in the hand (not folded) for showdown, but are skipped
///   when selecting the next actor.
/// - Other players must still act after someone goes all-in.
/// - End betting when either inHandCount <= 1 OR no players canAct OR
///   turnsRemaining hits 0.
/// - Each action (call/check/bet/fold/all-in) decrements turnsRemaining by 1.
/// - Advancing a turn skips folded/all-in players but still walks the seats so
///   we don't create extra phantom turns.
Future<void> advanceTurn(
  GameController controller,
  BuildContext context,
) async {
  // No betting in pregame lobby before cards are dealt.
  if (controller.viewState.stage == GameStage.pregame &&
      !controller.viewState.hasDealt) {
    return;
  }

  final players = controller.viewState.currentRoundPlayersMeta;
  if (players.isEmpty) return;

  // Players still in the hand (not folded).
  final inHandCount = players.where((player) {
    final hasFolded = player[FS_KEY_HAS_FOLDED];
    return !(hasFolded == true || hasFolded == 'true');
  }).length;

  // Players who can still act: in hand AND have chips > 0.
  final canActCount = players.where((player) {
    final hasFolded = player[FS_KEY_HAS_FOLDED];
    final chips = parseToInt(player[FS_KEY_CHIPS], fallback: 0);
    return !(hasFolded == true || hasFolded == 'true') && chips > 0;
  }).length;

  final gameId = controller.viewState.activeGameId;
  final roundId = controller.viewState.currentRoundId;
  if (gameId == null || roundId == null) return;

  // One action (check/call/bet/fold/all-in) just happened if we got here.
  // turnsRemaining tracks how many *more* actions this street should see.
  final currentRemaining = controller.viewState.turnsRemaining;
  final remainingAfterThisAction = currentRemaining > 0
      ? currentRemaining - 1
      : 0;

  // 1) Only one player left in hand -> hand ends immediately.
  if (inHandCount <= 1) {
    controller.setViewState(
      controller.viewState.copyWith(stage: GameStage.river, turnsRemaining: 0),
    );
    await controller.handlePlayPressed(context);
    return;
  }

  // 2) No one can act anymore (everyone left is all-in or has 0 chips).
  if (canActCount <= 0) {
    controller.setViewState(controller.viewState.copyWith(turnsRemaining: 0));
    await controller.handlePlayPressed(context);
    return;
  }

  // 3) Betting loop for this street has finished.
  if (remainingAfterThisAction <= 0) {
    controller.setViewState(controller.viewState.copyWith(turnsRemaining: 0));
    await controller.handlePlayPressed(context);
    return;
  }

  // Otherwise, find the next actionable player (in hand & chips > 0),
  // skipping folded and all-in seats.
  final currentIndex = controller.viewState.currentTurnIndex;
  final base = currentIndex >= 0 ? currentIndex : -1;
  int candidate = base;
  int steps = 0;
  int? nextIndex;

  while (steps < players.length) {
    candidate = (candidate + 1) % players.length;
    final f = players[candidate][FS_KEY_HAS_FOLDED];
    final chips = parseToInt(players[candidate][FS_KEY_CHIPS], fallback: 0);
    final isFolded = f == true || f == 'true';
    final canAct = !isFolded && chips > 0;
    if (canAct) {
      nextIndex = candidate;
      break;
    }
    steps++;
  }

  // If no one can act (e.g., all remaining are all-in), end betting.
  if (nextIndex == null) {
    controller.setViewState(controller.viewState.copyWith(turnsRemaining: 0));
    await controller.handlePlayPressed(context);
    return;
  }

  // Advance to the next actor with updated remaining turns.
  controller.setViewState(
    controller.viewState.copyWith(
      currentTurnIndex: nextIndex,
      turnsRemaining: remainingAfterThisAction,
    ),
  );

  await DbGames.nextPlayerTurn(
    gameId: gameId,
    roundId: roundId,
    nextTurnIndex: nextIndex,
    turnsLeft: remainingAfterThisAction,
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
  final bool canAddProfile = profile.chips > 0;
  final meta = hasProfileMeta
      ? List<Map<String, dynamic>>.from(
          controller.viewState.currentRoundPlayersMeta,
        )
      : [
          ...controller.viewState.currentRoundPlayersMeta,
          if (canAddProfile)
            {
              FS_KEY_PLAYER_USER_ID: profile.uid,
              FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
              FS_KEY_CHIPS: profile.chips,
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

  // Build a bet lookup that preserves the running total:
  // - start with what's in state.playerBets (running totals)
  // - fall back to any existing FS_KEY_BET_AMOUNT on meta if needed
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
