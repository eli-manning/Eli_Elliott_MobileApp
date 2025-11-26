part of 'game_controller.dart';

/// Bootstraps the controller when a game id is supplied.
Future<void> initController(GameController controller) async {
  final gameId = controller.initialGameId;
  if (gameId == null || gameId.isEmpty) return;

  controller.setViewState(controller.viewState.copyWith(activeGameId: () => gameId));
  controller._listenToRound(gameId);
  await controller._listenToGame(gameId);
  await controller._loadGameOwner(gameId);
}

/// Listens to the top-level game document so owner and settings stay fresh.
Future<void> attachGameListener(
  GameController controller,
  String gameId,
) async {
  controller._gameListener?.cancel();
  final docRef = FirebaseFirestore.instance
      .collection(FS_COL_GAMES)
      .doc(gameId);

  controller._gameListener = docRef.snapshots().listen((snapshot) {
    final data = snapshot.data();
    if (data == null) return;

    final allowRebuys =
        (data[FS_KEY_GAME_ALLOW_REBUYS] as bool?) ?? controller.viewState.allowRebuys;

    final ownerId =
        (data[FS_KEY_OWNER] as String?) ??
        (data[FS_KEY_CREATED_BY] as String?);
    if (ownerId != null && controller.viewState.gameOwnerId != ownerId) {
      controller.setViewState(
        controller.viewState.copyWith(
          gameOwnerId: () => ownerId,
          allowRebuys: allowRebuys,
        ),
      );
    }
    if (controller.viewState.allowRebuys != allowRebuys) {
      controller.setViewState(
        controller.viewState.copyWith(allowRebuys: allowRebuys),
      );
    }

    final minBuyIn = parseToInt(
      data[FS_KEY_GAME_MIN_BUY_IN],
      fallback: 0,
    );
    final activePlayers = _activePlayersFromRaw(
      data[FS_KEY_PLAYERS],
      minBuyIn,
    );
    // If the current owner has no chips, hand ownership to the first player with chips.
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
        final newOwnerId =
            (replacement[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
        if (newOwnerId.isNotEmpty && newOwnerId != ownerId) {
          FirebaseFirestore.instance
              .collection(FS_COL_GAMES)
              .doc(docRef.id)
              .update({
            FS_KEY_OWNER: newOwnerId,
            FS_KEY_CREATED_BY: newOwnerId,
          });
          controller.setViewState(
            controller.viewState.copyWith(gameOwnerId: () => newOwnerId),
          );
        }
      }
    }
    final lobbyPlayers = activePlayers.isEmpty
        ? [
            {
              FS_KEY_PLAYER_USER_ID: controller._profile.uid,
              FS_KEY_PLAYER_DISPLAY_NAME: controller._profile.wholeName,
              FS_KEY_CHIPS: controller._profile.chips,
            },
          ]
        : activePlayers;
    final isPregameLobby =
        controller.viewState.stage == GameStage.pregame &&
        !controller.viewState.hasDealt;
    if (isPregameLobby) {
      controller.setViewState(
        controller.viewState.copyWith(
          currentRoundPlayersMeta:
              List<Map<String, dynamic>>.from(lobbyPlayers),
        ),
      );
    }
  });
}

/// Listens to the latest round and mirrors it into providers + controller state.
void attachRoundListener(GameController controller, String gameId) {
  final roundsRef = FirebaseFirestore.instance
      .collection(FS_COL_GAMES)
      .doc(gameId)
      .collection(FS_SUBCOL_ROUNDS)
      .orderBy(FS_KEY_ROUND_NUMBER, descending: true)
      .limit(1);

  controller._roundListener?.cancel();
  controller._roundListener = roundsRef.snapshots().listen((snapshot) {
    if (snapshot.docs.isEmpty) return;

    final doc = snapshot.docs.first;
    final data = doc.data();

    final roundNumber =
        parseToInt(data[FS_KEY_ROUND_NUMBER], fallback: 0);
    
    final currentPot = parseToInt(data[FS_KEY_GAME_POT_AMOUNT], fallback: 0);

    final tableState = _parseTableState(data);
    controller._ref
        .read(tableCardProvider.notifier)
        .replaceWith(tableState.cards);

    final playerState = _parsePlayerState(controller, data);
    final playerHandNotifier =
        controller._ref.read(playerHandProvider.notifier);
    if (playerState.myCards != null) {
      playerHandNotifier.replaceWith(playerState.myCards!);
    } else {
      playerHandNotifier.reset();
    }

    _refreshRemainingDeck(
      controller,
      tableState.cards,
      playerState.roundHands,
    );

    final rolePlayers = _playersWithRoles(data);
    final highestBet =
        parseToInt(data[FS_KEY_HIGHEST_BET_AMOUNT], fallback: 0);
    final syncedPlayerBets = <String, int>{};
    for (final entry in rolePlayers) {
      final uid = (entry[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
      if (uid.isEmpty) continue;
      syncedPlayerBets[uid] = parseToInt(
        entry[FS_KEY_BET_AMOUNT],
        fallback: 0,
      );
    }

    final turnsLeft = parseToInt(
      data[FS_KEY_TURNS_LEFT],
      fallback: rolePlayers.length,
    );
    final showdownResults = _parseShowdownResults(data);

    controller.setViewState(controller.viewState.copyWith(
      playersWithRoles: rolePlayers,
      stage: gameStageFromKey(data[FS_KEY_ROUND_STAGE] as String?),
      revealedTableCards: tableState.revealedCount,
      currentRoundId: () => doc.id,
      currentRoundPlayersMeta: playerState.meta,
      currentRoundHands: playerState.roundHands,
      hasDealt: playerState.roundHands.isNotEmpty,
      nextRoundNumber: roundNumber + 1,
      currentTurnIndex:
          parseToInt(data[FS_KEY_TURN_INDEX], fallback: -1),
      turnsRemaining: turnsLeft >= 0 ? turnsLeft : rolePlayers.length,
      potAmount: currentPot,
      currentBetAmount: highestBet,
      playerBets: syncedPlayerBets,
      showdownResults: showdownResults,
    ));

    final needsLobbyPlayers =
        controller.viewState.stage == GameStage.pregame &&
        !controller.viewState.hasDealt &&
        controller.viewState.currentRoundPlayersMeta.isEmpty;
    if (needsLobbyPlayers) {
      unawaited(controller._refreshPregamePlayers());
    }
  });
}

/// Reads owner id from Firestore and caches it in state.
Future<String?> fetchGameOwner(
  GameController controller,
  String gameId,
) async {
  try {
    final doc = await FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .doc(gameId)
        .get();
    final data = doc.data();
    if (data == null) return controller.viewState.gameOwnerId;

    final ownerId =
        (data[FS_KEY_OWNER] as String?) ??
        (data[FS_KEY_CREATED_BY] as String?);
    if (ownerId == null) return controller.viewState.gameOwnerId;

    controller.setViewState(
      controller.viewState.copyWith(gameOwnerId: () => ownerId),
    );
    return ownerId;
  } catch (_) {
    return controller.viewState.gameOwnerId;
  }
}

/// Parses ints while gracefully handling Strings/null.
int parseToInt(dynamic value, {int fallback = -1}) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

/// Converts the table array into card objects + reveal count.
_TableState _parseTableState(Map<String, dynamic> data) {
  final rawCards = (data[FS_KEY_TABLE_CARDS] as List?) ?? [];
  final cards = rawCards
      .map((e) => PokerCard.fromJson(Map<String, dynamic>.from(e)))
      .toList();
  final revealedCount = rawCards.where((e) {
    final cardData = Map<String, dynamic>.from(e as Map);
    return cardData[FS_KEY_CARD_REVEALED] == true;
  }).length;
  return _TableState(cards: cards, revealedCount: revealedCount);
}

/// Extracts lightweight player meta + hole cards for the round.
_PlayerState _parsePlayerState(
  GameController controller,
  Map<String, dynamic> data,
) {
  final playersData = (data[FS_KEY_PLAYERS] as List?) ?? [];
  final meta = <Map<String, dynamic>>[];
  final roundHands = <String, List<PokerCard>>{};
  List<PokerCard>? myCards;
  final myUid = controller._profile.uid;

  for (final entry in playersData) {
    if (entry is! Map) continue;
    final playerMap = Map<String, dynamic>.from(
      entry.cast<String, dynamic>(),
    );
    final playerId = (playerMap[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    if (playerId.isEmpty) continue;

    final displayName =
        (playerMap[FS_KEY_PLAYER_DISPLAY_NAME] as String?) ?? '';
    final chips = parseToInt(playerMap[FS_KEY_CHIPS], fallback: 0);
    final foldedRaw = playerMap[FS_KEY_HAS_FOLDED];
    final hasFolded = foldedRaw == true || foldedRaw == 'true';
    meta.add({
      FS_KEY_PLAYER_USER_ID: playerId,
      FS_KEY_PLAYER_DISPLAY_NAME: displayName,
      FS_KEY_CHIPS: chips,
      FS_KEY_HAS_FOLDED: hasFolded,
    });

    final rawPlayerCards = (playerMap[FS_KEY_PLAYER_CARDS] as List?) ?? [];
    final parsedCards = <PokerCard>[];
    for (final rawCard in rawPlayerCards) {
      if (rawCard is Map) {
        parsedCards.add(
          PokerCard.fromJson(
            Map<String, dynamic>.from(rawCard.cast<String, dynamic>()),
          ),
        );
      }
    }
    roundHands[playerId] = parsedCards;
    if (playerId == myUid) myCards = parsedCards;
  }

  return _PlayerState(
    meta: meta,
    roundHands: roundHands,
    myCards: myCards,
  );
}

/// Updates the deck provider to exclude any card we have already dealt.
void _refreshRemainingDeck(
  GameController controller,
  List<PokerCard> tableCards,
  Map<String, List<PokerCard>> roundHands,
) {
  final usedCards = <PokerCard>{...tableCards};
  for (final cards in roundHands.values) {
    usedCards.addAll(cards);
  }
  final remainingDeck = startingCards
      .where((card) => !usedCards.contains(card))
      .toList();
  controller._ref.read(cardsProvider.notifier).replaceWith(remainingDeck);
}

/// Copies the raw players list and annotates each entry with a role.
List<Map<String, dynamic>> _playersWithRoles(
  Map<String, dynamic> data,
) {
  final players = List<Map<String, dynamic>>.from(
    data[FS_KEY_PLAYERS] ?? [],
  );
  final dealerIndex =
      parseToInt(data[FS_KEY_DEALER_INDEX], fallback: -1);
  final smallBlindIndex =
      parseToInt(data[FS_KEY_SMALL_BLIND_INDEX], fallback: -1);
  final bigBlindIndex =
      parseToInt(data[FS_KEY_BIG_BLIND_INDEX], fallback: -1);

  for (final player in players) {
    player[FS_KEY_CHIPS] = parseToInt(
      player[FS_KEY_CHIPS],
      fallback: 0,
    );
    if (player[FS_KEY_PLAYER_ACTIVE] == false ||
        parseToInt(player[FS_KEY_CHIPS], fallback: 0) <= 0) {
      player[FS_KEY_ROLE] = '';
      continue; // spectating / busted: no role assigned
    }
  }

  for (var i = 0; i < players.length; i++) {
    final isDealer = i == dealerIndex;
    final isSmall = i == smallBlindIndex;
    final isBig = i == bigBlindIndex;

    String role = '';
    if (isDealer && isSmall) {
      role = 'Dealer / Small Blind';
    } else if (isDealer) {
      role = 'Dealer';
    } else if (isSmall) {
      role = 'Small Blind';
    } else if (isBig) {
      role = 'Big Blind';
    }
    players[i][FS_KEY_ROLE] = role;
  }

  return players;
}

List<Map<String, dynamic>> _parseShowdownResults(
  Map<String, dynamic> data,
) {
  final raw = data[FS_KEY_SHOWDOWN_RESULTS];
  if (raw is! List) return const [];

  final results = <Map<String, dynamic>>[];
  for (final entry in raw) {
    if (entry is! Map) continue;
    final map = Map<String, dynamic>.from(entry.cast<String, dynamic>());
    final rawCards = (map['cards'] as List?) ?? const [];
    final cards = rawCards
        .whereType<Map>()
        .map(
          (card) => PokerCard.fromJson(
            Map<String, dynamic>.from(card.cast<String, dynamic>()),
          ),
        )
        .toList();
    map['cards'] = cards;
    results.add(map);
  }
  return results;
}

class _TableState {
  const _TableState({required this.cards, required this.revealedCount});

  final List<PokerCard> cards;
  final int revealedCount;
}

class _PlayerState {
  const _PlayerState({
    required this.meta,
    required this.roundHands,
    required this.myCards,
  });

  final List<Map<String, dynamic>> meta;
  final Map<String, List<PokerCard>> roundHands;
  final List<PokerCard>? myCards;
}
