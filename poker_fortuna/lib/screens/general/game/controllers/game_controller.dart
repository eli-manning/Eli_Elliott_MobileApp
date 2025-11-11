import 'dart:async';
import 'dart:math';

import 'package:csc322_starter_app/data/initial_cards.dart';
import 'package:csc322_starter_app/db_helpers/db_games.dart';
import 'package:csc322_starter_app/db_helpers/firestore_keys.dart';
import 'package:csc322_starter_app/main.dart';
import 'package:csc322_starter_app/models/card.dart';
import 'package:csc322_starter_app/providers/available_cards.dart';
import 'package:csc322_starter_app/providers/player_hand.dart';
import 'package:csc322_starter_app/providers/provider_user_profile.dart';
import 'package:csc322_starter_app/providers/table_cards.dart';
import 'package:csc322_starter_app/screens/general/edit_game.dart';
import 'package:csc322_starter_app/util/message_display/snackbar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../models/game_stage.dart';
import '../models/game_view_state.dart';

final gameControllerProvider = StateNotifierProvider.autoDispose
    .family<GameController, GameViewState, String?>(
      (ref, initialGameId) => GameController(ref, initialGameId: initialGameId),
    );

class GameController extends StateNotifier<GameViewState> {
  GameController(this._ref, {required this.initialGameId})
    : _random = Random(),
      super(GameViewState.initial()) {
    _init();
  }

  final Ref _ref;
  final String? initialGameId;
  final Random _random;

  StreamSubscription<QuerySnapshot>? _roundListener;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _gameListener;

  ProviderUserProfile get _profile => _ref.read(providerUserProfile);

  Future<void> _init() async {
    if (initialGameId == null || initialGameId!.isEmpty) return;
    state = state.copyWith(activeGameId: () => initialGameId);
    _listenToRound(initialGameId!);
    _listenToGame(initialGameId!);
    await _loadGameOwner(initialGameId!);
  }

  Future<void> handlePlayPressed(BuildContext context) async {
    if (state.isSavingRound) return;

    final profile = _profile;
    if (profile.uid.isEmpty) {
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Please sign in before saving rounds.',
        context,
      );
      return;
    }

    bool createNewRound = false;

    if (!state.hasDealt || state.stage == GameStage.river) {
      final started = await _startNewRound(context, profile);
      if (!started) return;
      createNewRound = true;
    } else if (state.stage == GameStage.preflop) {
      state = state.copyWith(
        revealedTableCards: state.revealedTableCards < 3
            ? 3
            : state.revealedTableCards,
        stage: GameStage.flop,
      );
    } else if (state.stage == GameStage.flop) {
      state = state.copyWith(revealedTableCards: 4, stage: GameStage.turn);
    } else if (state.stage == GameStage.turn) {
      state = state.copyWith(revealedTableCards: 5, stage: GameStage.river);
    }

    await _persistRound(
      context: context,
      createNewRound: createNewRound,
      profile: profile,
    );
  }

  Future<void> editGame(BuildContext context) async {
    final gameId = state.activeGameId;
    if (gameId == null) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'No active game to edit.',
        context,
      );
      return;
    }

    final profile = _profile;
    if (profile.uid.isEmpty) {
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Please sign in to edit game settings.',
        context,
      );
      return;
    }

    final ownerId = state.gameOwnerId ?? await _loadGameOwner(gameId);
    if (ownerId == null) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'Owner information unavailable. Try again shortly.',
        context,
      );
      return;
    }

    if (ownerId != profile.uid) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'Only the game owner can change settings.',
        context,
      );
      return;
    }

    final newOwnerId = await Navigator.of(context).push<String?>(
      MaterialPageRoute(builder: (_) => GameEditScreen(gameId: gameId)),
    );

    if (newOwnerId != null && newOwnerId.isNotEmpty) {
      state = state.copyWith(gameOwnerId: () => newOwnerId);
    } else {
      await _loadGameOwner(gameId);
    }
  }

  Future<bool> confirmExit(BuildContext context) async {
    if (state.isSavingRound) return false;

    final profile = _profile;
    final isOwner = state.gameOwnerId == profile.uid;
    final players = await _loadActivePlayers(
      profile: profile,
      context: context,
    );
    final canLeave = !isOwner || players.length <= 1;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave game?'),
        content: const Text(
          'Your current hand/round progress will be left as-is.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () {
              if (canLeave) {
                Navigator.of(ctx).pop(true);
              } else {
                Snackbar.show(
                  SnackbarDisplayType.SB_WARNING,
                  'Please assign a new owner before leaving the game.',
                  context,
                );
                Navigator.of(ctx).pop(false);
              }
            },
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    final ok = result ?? false;
    if (ok) await _leaveGameIfAny();
    return ok;
  }

  Future<void> _listenToGame(String gameId) async {
    _gameListener?.cancel();
    final docRef = FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .doc(gameId);
    _gameListener = docRef.snapshots().listen((snapshot) {
      final data = snapshot.data();
      if (data == null) return;
      final ownerId =
          (data[FS_KEY_OWNER] as String?) ??
          (data[FS_KEY_CREATED_BY] as String?);
      if (ownerId == null) return;
      if (state.gameOwnerId != ownerId) {
        state = state.copyWith(gameOwnerId: () => ownerId);
      }
    });
  }

  void _listenToRound(String gameId) {
    final roundsRef = FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .doc(gameId)
        .collection(FS_SUBCOL_ROUNDS)
        .orderBy(FS_KEY_ROUND_NUMBER, descending: true)
        .limit(1);

    _roundListener?.cancel();
    _roundListener = roundsRef.snapshots().listen((snapshot) {
      if (snapshot.docs.isEmpty) return;

      final doc = snapshot.docs.first;
      final data = doc.data();
      final roundNumber = _asInt(data[FS_KEY_ROUND_NUMBER], fallback: 0);

      final rawCards = (data[FS_KEY_TABLE_CARDS] as List?) ?? [];
      final tableCards = rawCards
          .map((e) => PokerCard.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final revealedCount = rawCards.where((e) {
        final m = Map<String, dynamic>.from(e);
        return m[FS_KEY_CARD_REVEALED] == true;
      }).length;

      _ref.read(tableCardProvider.notifier).replaceWith(tableCards);

      final playersData = (data[FS_KEY_PLAYERS] as List?) ?? [];
      final meta = <Map<String, dynamic>>[];
      final roundHands = <String, List<PokerCard>>{};
      List<PokerCard>? myCards;

      final myUid = _profile.uid;

      for (final entry in playersData) {
        if (entry is! Map) continue;
        final playerMap = Map<String, dynamic>.from(
          entry.cast<String, dynamic>(),
        );

        final playerId = (playerMap[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
        if (playerId.isEmpty) continue;

        final displayName =
            (playerMap[FS_KEY_PLAYER_DISPLAY_NAME] as String?) ?? '';
        final chips = _asInt(playerMap[FS_KEY_CHIPS], fallback: 0);
        meta.add({
          FS_KEY_PLAYER_USER_ID: playerId,
          FS_KEY_PLAYER_DISPLAY_NAME: displayName,
          FS_KEY_CHIPS: chips,
        });
        playerMap[FS_KEY_CHIPS] = chips;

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

      if (myCards != null) {
        _ref.read(playerHandProvider.notifier).replaceWith(myCards);
      }

      final usedCards = <PokerCard>{};
      usedCards.addAll(tableCards);
      for (final cards in roundHands.values) {
        usedCards.addAll(cards);
      }

      final remainingDeck = startingCards
          .where((card) => !usedCards.contains(card))
          .toList();
      _ref.read(cardsProvider.notifier).replaceWith(remainingDeck);

      final dealerIndex = _asInt(data[FS_KEY_DEALER_INDEX], fallback: -1);
      final smallBlindIndex = _asInt(
        data[FS_KEY_SMALL_BLIND_INDEX],
        fallback: -1,
      );
      final bigBlindIndex = _asInt(data[FS_KEY_BIG_BLIND_INDEX], fallback: -1);
      final turnIndex = _asInt(data[FS_KEY_TURN_INDEX], fallback: -1);

      final players = List<Map<String, dynamic>>.from(
        data[FS_KEY_PLAYERS] ?? [],
      );
      for (final player in players) {
        player[FS_KEY_CHIPS] = _asInt(player[FS_KEY_CHIPS], fallback: 0);
      }

      for (int i = 0; i < players.length; i++) {
        final isDealer = i == dealerIndex;
        final isSmallBlind = i == smallBlindIndex;
        final isBigBlind = i == bigBlindIndex;

        String role = '';
        if (isDealer && isSmallBlind) {
          role = 'Dealer / Small Blind';
        } else if (isDealer) {
          role = 'Dealer';
        } else if (isSmallBlind) {
          role = 'Small Blind';
        } else if (isBigBlind) {
          role = 'Big Blind';
        }

        players[i][FS_KEY_ROLE] = role;
      }

      state = state.copyWith(
        playersWithRoles: players,
        stage: gameStageFromKey(data[FS_KEY_ROUND_STAGE] as String?),
        revealedTableCards: revealedCount,
        currentRoundId: () => doc.id,
        currentRoundPlayersMeta: meta,
        currentRoundHands: roundHands,
        hasDealt: roundHands.isNotEmpty,
        nextRoundNumber: roundNumber + 1,
        currentTurnIndex: turnIndex,
      );
    });
  }

  int _asInt(dynamic v, {int fallback = -1}) {
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  Future<String?> _loadGameOwner(String gameId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection(FS_COL_GAMES)
          .doc(gameId)
          .get();
      final data = doc.data();
      if (data == null) return state.gameOwnerId;
      final ownerId =
          (data[FS_KEY_OWNER] as String?) ??
          (data[FS_KEY_CREATED_BY] as String?);
      if (ownerId == null) return state.gameOwnerId;
      state = state.copyWith(gameOwnerId: () => ownerId);
      return ownerId;
    } catch (_) {
      return state.gameOwnerId;
    }
  }

  Future<void> _leaveGameIfAny() async {
    final gameId = state.activeGameId;
    if (gameId == null || gameId.isEmpty) return;
    final uid = _profile.uid;
    if (uid.isEmpty) return;
    try {
      await DbGames.leaveGame(gameId: gameId, userId: uid);
    } catch (e) {
      debugPrint('Failed to leave game: $e');
    }
  }

  Future<List<Map<String, dynamic>>> _loadActivePlayers({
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

    final gameId = state.activeGameId;
    if (gameId == null) return fallback;

    try {
      final doc = await FirebaseFirestore.instance
          .collection(FS_COL_GAMES)
          .doc(gameId)
          .get();

      final data = doc.data();
      if (data == null) return fallback;

      final rawPlayers = data[FS_KEY_PLAYERS];
      final activePlayers = <Map<String, dynamic>>[];

      final gameSnap = await FirebaseFirestore.instance
          .collection(FS_COL_GAMES)
          .doc(gameId)
          .get();
      final gameData = gameSnap.data() ?? {};

      final int minBuyIn = _asInt(
        gameData[FS_KEY_GAME_MIN_BUY_IN],
        fallback: 0,
      );

      if (rawPlayers is List) {
        for (final value in rawPlayers) {
          if (value is! Map) continue;
          final entry = Map<String, dynamic>.from(
            value.cast<String, dynamic>(),
          );
          if (entry[FS_KEY_PLAYER_ACTIVE] != false &&
              entry.containsKey(FS_KEY_PLAYER_USER_ID)) {
            final chips = _asInt(
              entry[FS_KEY_CHIPS],
              fallback: minBuyIn,
            );
            activePlayers.add({
              FS_KEY_PLAYER_USER_ID: entry[FS_KEY_PLAYER_USER_ID],
              FS_KEY_PLAYER_DISPLAY_NAME:
                  entry[FS_KEY_PLAYER_DISPLAY_NAME] ?? '',
              FS_KEY_CHIPS: chips,
            });
          }
        }
      } else if (rawPlayers is Map) {
        rawPlayers.forEach((key, value) {
          if (value is! Map) return;
          final entry = Map<String, dynamic>.from(
            value.cast<String, dynamic>(),
          );
          if (entry[FS_KEY_PLAYER_ACTIVE] != false) {
            final chips = _asInt(
              entry[FS_KEY_CHIPS],
              fallback: minBuyIn,
            );
            activePlayers.add({
              FS_KEY_PLAYER_USER_ID: entry[FS_KEY_PLAYER_USER_ID] ?? key,
              FS_KEY_PLAYER_DISPLAY_NAME:
                  entry[FS_KEY_PLAYER_DISPLAY_NAME] ?? '',
              FS_KEY_CHIPS: chips,
            });
          }
        });
      } else {
        return fallback;
      }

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

  List<Map<String, dynamic>> _orderPlayersForRound(
    List<Map<String, dynamic>> players,
  ) {
    if (players.length <= 1) {
      return List<Map<String, dynamic>>.from(players);
    }

    final lastOrder = state.playersWithRoles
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
      final nameCompare = nameA.compareTo(nameB);
      if (nameCompare != 0) return nameCompare;
      return uidA.compareTo(uidB);
    });

    return ordered;
  }

  Future<bool> _startNewRound(
    BuildContext context,
    ProviderUserProfile profile,
  ) async {
    final activePlayers = await _loadActivePlayers(
      profile: profile,
      context: context,
    );
    final orderedPlayers = _orderPlayersForRound(activePlayers);
    final cardsNeeded = orderedPlayers.length * 2 + 5;

    var deckCount = _ref.read(cardsProvider).length;
    if (deckCount < cardsNeeded) {
      Snackbar.show(
        SnackbarDisplayType.SB_INFO,
        'Reshuffling: not enough cards to deal a new hand.',
        context,
      );
      _ref.read(cardsProvider.notifier).resetDeck();
      deckCount = _ref.read(cardsProvider).length;
      if (deckCount < cardsNeeded) {
        Snackbar.show(
          SnackbarDisplayType.SB_ERROR,
          'Still not enough cards to deal. Try again soon.',
          context,
        );
        return false;
      }
    }

    _clear();
    state = state.copyWith(
      currentRoundPlayersMeta: orderedPlayers,
      currentRoundHands: {},
      hasDealt: true,
      revealedTableCards: 0,
      stage: GameStage.preflop,
      currentRoundId: () => null,
    );

    final roundHands = <String, List<PokerCard>>{};

    for (final player in orderedPlayers) {
      final uid = (player[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
      if (uid.isEmpty) continue;
      final cards = <PokerCard>[];
      for (var i = 0; i < 2; i++) {
        final c = _takeRandomCard();
        if (c == null) return false;
        cards.add(c);
      }
      roundHands[uid] = cards;
    }

    state = state.copyWith(currentRoundHands: roundHands);

    final myCards = roundHands[profile.uid] ?? <PokerCard>[];
    _ref.read(playerHandProvider.notifier).replaceWith(myCards);

    for (var i = 0; i < 5; i++) {
      final c = _takeRandomCard();
      if (c == null) return false;
      _ref.read(tableCardProvider.notifier).addCard(c);
    }

    return true;
  }

  void _clear() {
    _ref.read(playerHandProvider.notifier).reset();
    _ref.read(tableCardProvider.notifier).reset();
    state = state.copyWith(
      currentRoundPlayersMeta: const [],
      currentRoundHands: const {},
    );
  }

  PokerCard? _takeRandomCard() {
    final deck = _ref.read(cardsProvider);
    if (deck.isEmpty) {
      return null;
    }
    final index = _random.nextInt(deck.length);
    final drawnCard = deck[index];
    _ref.read(cardsProvider.notifier).removeCard(drawnCard);
    return drawnCard;
  }

  Future<void> _persistRound({
    required BuildContext context,
    required bool createNewRound,
    required ProviderUserProfile profile,
  }) async {
    final playerCards = List<PokerCard>.from(_ref.read(playerHandProvider));
    final tableCards = List<PokerCard>.from(_ref.read(tableCardProvider));

    if (playerCards.isEmpty && tableCards.isEmpty) return;

    state = state.copyWith(isSavingRound: true);

    try {
      var gameId = state.activeGameId;
      if (gameId == null) {
        final createdGameId = await DbGames.createGame(profile: profile);
        _listenToRound(createdGameId);
        _listenToGame(createdGameId);
        state = state.copyWith(
          activeGameId: () => createdGameId,
          gameOwnerId: () => profile.uid,
        );
        gameId = createdGameId;
      }

      final roundHands = Map<String, List<PokerCard>>.from(
        state.currentRoundHands,
      );
      roundHands[profile.uid] = List<PokerCard>.from(playerCards);

      final hasProfileMeta = state.currentRoundPlayersMeta.any(
        (p) => p[FS_KEY_PLAYER_USER_ID] == profile.uid,
      );
      final updatedMeta = hasProfileMeta
          ? List<Map<String, dynamic>>.from(state.currentRoundPlayersMeta)
          : [
              ...state.currentRoundPlayersMeta,
              {
                FS_KEY_PLAYER_USER_ID: profile.uid,
                FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
                FS_KEY_CHIPS: 0,
              },
            ];

      final seen = <String>{};
      final playersPayload = <Map<String, dynamic>>[];
      final chipsLookup = <String, int>{};

      for (final meta in updatedMeta) {
        final metaUid = (meta[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
        if (metaUid.isEmpty) continue;
        chipsLookup[metaUid] = _asInt(meta[FS_KEY_CHIPS], fallback: 0);
      }

      for (final p in updatedMeta) {
        final uid = (p[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
        if (uid.isEmpty || seen.contains(uid)) continue;
        seen.add(uid);

        final displayName = (p[FS_KEY_PLAYER_DISPLAY_NAME] as String?) ?? '';
        final cards = roundHands[uid] ?? <PokerCard>[];
        final chips = chipsLookup[uid] ?? 0;

        playersPayload.add({
          FS_KEY_PLAYER_USER_ID: uid,
          FS_KEY_PLAYER_DISPLAY_NAME: displayName,
          FS_KEY_BET_AMOUNT: 0,
          FS_KEY_CHIPS: chips,
          FS_KEY_PLAYER_CARDS: cards.map((c) => c.toJson()).toList(),
        });
      }

      for (final entry in roundHands.entries) {
        if (seen.contains(entry.key)) continue;
        final chips = chipsLookup[entry.key] ?? 0;
        playersPayload.add({
          FS_KEY_PLAYER_USER_ID: entry.key,
          FS_KEY_PLAYER_DISPLAY_NAME: entry.key == profile.uid
              ? profile.wholeName
              : '',
          FS_KEY_CHIPS: chips,
          FS_KEY_PLAYER_CARDS: entry.value.map((c) => c.toJson()).toList(),
        });
      }

      if (playersPayload.isEmpty) {
        playersPayload.add({
          FS_KEY_PLAYER_USER_ID: profile.uid,
          FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
          FS_KEY_CHIPS: chipsLookup[profile.uid] ?? 0,
          FS_KEY_PLAYER_CARDS: playerCards.map((c) => c.toJson()).toList(),
        });
      }

      final tablePayload = tableCards.asMap().entries.map((entry) {
        final card = entry.value;
        return {
          ...card.toJson(),
          FS_KEY_CARD_REVEALED: entry.key < state.revealedTableCards,
        };
      }).toList();

      final numPlayers = playersPayload.length;
      if (numPlayers == 0) {
        Snackbar.show(
          SnackbarDisplayType.SB_ERROR,
          'Cannot assign roles without players.',
          context,
        );
        return;
      }

      final bool updatingExistingRound =
          !createNewRound &&
          state.currentRoundId != null &&
          state.nextRoundNumber > 1;
      final int effectiveRoundNumber = updatingExistingRound
          ? state.nextRoundNumber - 1
          : state.nextRoundNumber;

      final dealerIndex = (effectiveRoundNumber - 1) % numPlayers;
      final bool twoPlayerTable = numPlayers == 2;
      final smallBlindIndex = numPlayers >= 2
          ? (twoPlayerTable ? dealerIndex : (effectiveRoundNumber) % numPlayers)
          : -1;
      final bigBlindIndex = numPlayers >= 2
          ? (twoPlayerTable
                ? (dealerIndex + 1) % numPlayers
                : numPlayers >= 3
                ? (effectiveRoundNumber + 1) % numPlayers
                : (effectiveRoundNumber) % numPlayers)
          : -1;
      state = state.copyWith(currentTurnIndex: smallBlindIndex);

      final stageString = gameStageToKey(state.stage);
      if (createNewRound || state.currentRoundId == null) {
        final roundId = await DbGames.addRound(
          gameId: gameId,
          roundNumber: state.nextRoundNumber,
          stage: stageString,
          players: playersPayload,
          tableCards: tablePayload,
          dealerIndex: dealerIndex,
          smallBlindIndex: smallBlindIndex,
          bigBlindIndex: bigBlindIndex,
        );
        state = state.copyWith(
          currentRoundId: () => roundId,
          lastSavedRoundId: () => roundId,
          nextRoundNumber: state.nextRoundNumber + 1,
        );
        Snackbar.show(
          SnackbarDisplayType.SB_SUCCESS,
          'Started round ${state.nextRoundNumber - 1} for game $gameId.',
          context,
        );
      } else {
        await DbGames.updateRound(
          gameId: gameId,
          roundId: state.currentRoundId!,
          stage: stageString,
          players: playersPayload,
          tableCards: tablePayload,
          turnIndex: smallBlindIndex,
        );
        await DbGames.nextPlayerTurn(
          gameId: gameId,
          roundId: state.currentRoundId!,
          nextTurnIndex: smallBlindIndex,
        );
        state = state.copyWith(lastSavedRoundId: () => state.currentRoundId);
        Snackbar.show(
          SnackbarDisplayType.SB_INFO,
          'Updated round ${state.nextRoundNumber - 1} to stage ${gameStageToDisplay(state.stage)}.',
          context,
        );
      }

      state = state.copyWith(
        currentRoundPlayersMeta: updatedMeta,
        currentRoundHands: roundHands,
      );
    } catch (e) {
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Could not save round: $e',
        context,
      );
    } finally {
      state = state.copyWith(isSavingRound: false);
    }
  }

  @override
  void dispose() {
    _roundListener?.cancel();
    _gameListener?.cancel();
    super.dispose();
  }

  void nextTurn() {
    final players = state.currentRoundPlayersMeta;
    if (players.isEmpty) return;
    final gameId = state.activeGameId;
    final roundId = state.currentRoundId;
    if (gameId == null || roundId == null) return;

    final currentIndex = state.currentTurnIndex;
    final base = currentIndex >= 0 ? currentIndex : -1;
    final nextIndex = (base + 1) % players.length;

    state = state.copyWith(currentTurnIndex: nextIndex);
    DbGames.nextPlayerTurn(
      gameId: gameId,
      roundId: roundId,
      nextTurnIndex: nextIndex,
    );
  }

  void placeBet(String playerId, int amount) {
    if (amount <= 0) return;

    final betUpdate = _prepareBetUpdate(playerId, amount);
    if (betUpdate == null) return;

    final currentBets = {...state.playerBets};
    final previousBet = currentBets[playerId] ?? 0;
    final betAmount = betUpdate.betAmount;
    currentBets[playerId] = previousBet + betAmount;

    final newPot = state.potAmount + betAmount;
    final newCurrentBet = currentBets.values.fold(0, (a, b) => a > b ? a : b);

    final playersWithBetAmounts = betUpdate.playersWithRoles.map((player) {
      final updated = Map<String, dynamic>.from(player);
      final uid = updated[FS_KEY_PLAYER_USER_ID] as String?;
      if (uid != null) {
        updated[FS_KEY_BET_AMOUNT] = currentBets[uid] ?? 0;
      }
      return updated;
    }).toList();

    state = state.copyWith(
      playersWithRoles: playersWithBetAmounts,
      currentRoundPlayersMeta: betUpdate.roundMeta,
      playerBets: currentBets,
      potAmount: newPot,
      currentBetAmount: newCurrentBet,
    );

    unawaited(_syncGamePlayerChips(playerId, betUpdate.remainingChips));

    final gameId = state.activeGameId;
    final roundId = state.currentRoundId;
    if (gameId != null && roundId != null) {
      DbGames.updateRound(
        gameId: gameId,
        roundId: roundId,
        stage: gameStageToKey(state.stage),
        players: playersWithBetAmounts,
        tableCards: _ref
            .read(tableCardProvider)
            .map((c) => c.toJson())
            .toList(),
        turnIndex: state.currentTurnIndex,
      );
    }
  }

  _BetUpdate? _prepareBetUpdate(String playerId, int requestedAmount) {
    final players =
        List<Map<String, dynamic>>.from(state.playersWithRoles);
    final meta =
        List<Map<String, dynamic>>.from(state.currentRoundPlayersMeta);

    final available = _chipsForPlayer(playerId, players, meta);
    if (available == null || available <= 0) return null;

    final betAmount = min(requestedAmount, available);
    if (betAmount <= 0) return null;
    final remaining = available - betAmount;

    _assignChips(players, playerId, remaining);
    _assignChips(meta, playerId, remaining);

    return _BetUpdate(
      betAmount: betAmount,
      remainingChips: remaining,
      playersWithRoles: players,
      roundMeta: meta,
    );
  }

  int? _chipsForPlayer(
    String playerId,
    List<Map<String, dynamic>> players,
    List<Map<String, dynamic>> meta,
  ) {
    final fromPlayers = _chipsFromList(players, playerId);
    if (fromPlayers != null) return fromPlayers;
    return _chipsFromList(meta, playerId);
  }

  int? _chipsFromList(List<Map<String, dynamic>> list, String playerId) {
    for (int i = 0; i < list.length; i++) {
      final entry = list[i];
      if ((entry[FS_KEY_PLAYER_USER_ID] as String?) == playerId) {
        return _asInt(entry[FS_KEY_CHIPS], fallback: 0);
      }
    }
    return null;
  }

  void _assignChips(
    List<Map<String, dynamic>> list,
    String playerId,
    int chips,
  ) {
    for (int i = 0; i < list.length; i++) {
      final entry = Map<String, dynamic>.from(list[i]);
      if ((entry[FS_KEY_PLAYER_USER_ID] as String?) == playerId) {
        entry[FS_KEY_CHIPS] = chips;
        list[i] = entry;
        break;
      }
    }
  }

  Future<void> _syncGamePlayerChips(String playerId, int chips) async {
    final gameId = state.activeGameId;
    if (gameId == null) return;

    final gameRef =
        FirebaseFirestore.instance.collection(FS_COL_GAMES).doc(gameId);
    try {
      await gameRef.update({
        '$FS_KEY_PLAYERS.$playerId.$FS_KEY_CHIPS': chips,
      });
      return;
    } catch (_) {
      // fall through to fallback update below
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
          final map = Map<String, dynamic>.from(
            entry.cast<String, dynamic>(),
          );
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
}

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
