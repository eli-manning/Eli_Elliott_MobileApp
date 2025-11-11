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
  final orderedPlayers =
      orderPlayersForRoundInternal(controller, activePlayers);

  final cardsNeeded = orderedPlayers.length * 2 + 5;
  if (!_ensureDeckHasCards(controller, cardsNeeded, context)) {
    return false;
  }

  controller._clear();
  controller.setViewState(controller.viewState.copyWith(
    currentRoundPlayersMeta: orderedPlayers,
    currentRoundHands: {},
    hasDealt: true,
    revealedTableCards: 0,
    stage: GameStage.preflop,
    currentRoundId: () => null,
  ));

  final roundHands = _dealHoleCards(
    controller: controller,
    orderedPlayers: orderedPlayers,
    context: context,
  );
  if (roundHands == null) return false;

  controller.setViewState(controller.viewState.copyWith(currentRoundHands: roundHands));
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
  final tableCards =
      List<PokerCard>.from(controller._ref.read(tableCardProvider));
  final playerCards =
      List<PokerCard>.from(controller._ref.read(playerHandProvider));
  if (tableCards.isEmpty && playerCards.isEmpty) return;

  controller.setViewState(controller.viewState.copyWith(isSavingRound: true));

  try {
    final gameId = await _ensureActiveGame(controller, profile);
    if (gameId == null) return;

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
      createNewRound: createNewRound,
    );

    final stageString = gameStageToKey(controller.viewState.stage);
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
      );
      controller.setViewState(controller.viewState.copyWith(
        currentRoundId: () => roundId,
        lastSavedRoundId: () => roundId,
        nextRoundNumber: controller.viewState.nextRoundNumber + 1,
      ));
      Snackbar.show(
        SnackbarDisplayType.SB_SUCCESS,
        'Started round ${controller.viewState.nextRoundNumber - 1} for game $gameId.',
        context,
      );
    } else {
      await DbGames.updateRound(
        gameId: gameId,
        roundId: controller.viewState.currentRoundId!,
        stage: stageString,
        players: payload.players,
        tableCards: tablePayload,
        turnIndex: roleInfo.smallBlindIndex,
      );
      await DbGames.nextPlayerTurn(
        gameId: gameId,
        roundId: controller.viewState.currentRoundId!,
        nextTurnIndex: roleInfo.smallBlindIndex,
      );
      controller.setViewState(controller.viewState.copyWith(
        lastSavedRoundId: () => controller.viewState.currentRoundId,
      ));
      Snackbar.show(
        SnackbarDisplayType.SB_INFO,
        'Updated round ${controller.viewState.nextRoundNumber - 1} to stage ${gameStageToDisplay(controller.viewState.stage)}.',
        context,
      );
    }

    controller.setViewState(controller.viewState.copyWith(
      currentRoundPlayersMeta: payload.meta,
      currentRoundHands: payload.roundHands,
      currentTurnIndex: roleInfo.smallBlindIndex,
    ));
  } catch (e) {
    Snackbar.show(
      SnackbarDisplayType.SB_ERROR,
      'Could not save round: $e',
      context,
    );
  } finally {
    controller.setViewState(controller.viewState.copyWith(isSavingRound: false));
  }
}

void advanceTurn(GameController controller) {
  final players = controller.viewState.currentRoundPlayersMeta;
  if (players.isEmpty) return;

  final gameId = controller.viewState.activeGameId;
  final roundId = controller.viewState.currentRoundId;
  if (gameId == null || roundId == null) return;

  final currentIndex = controller.viewState.currentTurnIndex;
  final base = currentIndex >= 0 ? currentIndex : -1;
  final nextIndex = (base + 1) % players.length;

  controller.setViewState(controller.viewState.copyWith(currentTurnIndex: nextIndex));

  DbGames.nextPlayerTurn(
    gameId: gameId,
    roundId: roundId,
    nextTurnIndex: nextIndex,
  );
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
  controller.setViewState(controller.viewState.copyWith(
    activeGameId: () => createdGameId,
    gameOwnerId: () => profile.uid,
  ));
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
          },
        ];

  final chipsLookup = <String, int>{};
  for (final entry in meta) {
    final uid = (entry[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    if (uid.isEmpty) continue;
    chipsLookup[uid] = parseToInt(entry[FS_KEY_CHIPS], fallback: 0);
  }

  final seen = <String>{};
  final playersPayload = <Map<String, dynamic>>[];
  for (final entry in meta) {
    final uid = (entry[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    if (uid.isEmpty || !seen.add(uid)) continue;

    final cards = roundHands[uid] ?? <PokerCard>[];
    playersPayload.add({
      FS_KEY_PLAYER_USER_ID: uid,
      FS_KEY_PLAYER_DISPLAY_NAME:
          entry[FS_KEY_PLAYER_DISPLAY_NAME] ?? '',
      FS_KEY_BET_AMOUNT: 0,
      FS_KEY_CHIPS: chipsLookup[uid] ?? 0,
      FS_KEY_PLAYER_CARDS: cards.map((c) => c.toJson()).toList(),
      FS_KEY_HAS_FOLDED: false,
    });
  }

  for (final entry in roundHands.entries) {
    if (seen.contains(entry.key)) continue;
    playersPayload.add({
      FS_KEY_PLAYER_USER_ID: entry.key,
      FS_KEY_PLAYER_DISPLAY_NAME:
          entry.key == profile.uid ? profile.wholeName : '',
      FS_KEY_CHIPS: chipsLookup[entry.key] ?? 0,
      FS_KEY_PLAYER_CARDS: entry.value.map((c) => c.toJson()).toList(),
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
    return {
      ...card.toJson(),
      FS_KEY_CARD_REVEALED: entry.key < revealedCount,
    };
  }).toList();
}

/// Calculates dealer / blind indexes for the next round.
_RoleInfo _roleInfo({
  required GameController controller,
  required int playerCount,
  required bool createNewRound,
}) {
  final updatingExistingRound =
      !createNewRound &&
      controller.viewState.currentRoundId != null &&
      controller.viewState.nextRoundNumber > 1;
  final effectiveRoundNumber = updatingExistingRound
      ? controller.viewState.nextRoundNumber - 1
      : controller.viewState.nextRoundNumber;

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
