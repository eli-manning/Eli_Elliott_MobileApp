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

/// Exposes a [GameController] instance keyed by an optional initial gameId.
/// - autoDispose: controller will be disposed when no longer listened to.
/// - family: allows passing `initialGameId` per screen.
final gameControllerProvider = StateNotifierProvider.autoDispose
    .family<GameController, GameViewState, String?>(
      (ref, initialGameId) => GameController(ref, initialGameId: initialGameId),
    );

/// Central controller for the poker table screen.
/// Holds UI state ([GameViewState]), reacts to user actions,
/// and syncs with Firestore game/round documents.
class GameController extends StateNotifier<GameViewState> {
  GameController(this._ref, {required this.initialGameId})
    : _random = Random(),
      super(GameViewState.initial()) {
    // On construction, perform initial setup:
    // - adopt initial game id
    // - begin listening for game/round changes
    // - load owner info
    _init();
  }

  final Ref _ref; // Riverpod ref for reading/writing providers
  final String? initialGameId; // Optional game id passed by router
  final Random _random; // RNG used for drawing cards from deck

  // Live Firestore listeners, disposed with controller
  StreamSubscription<QuerySnapshot>? _roundListener; // listens to latest round
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _gameListener; // listens to game doc

  // Convenience getter for the signed-in user's profile
  ProviderUserProfile get _profile => _ref.read(providerUserProfile);

  /// Initial bootstrapping for an existing game id:
  /// - set activeGameId into state
  /// - wire up listeners to rounds and game doc
  /// - fetch and cache owner id
  Future<void> _init() async {
    if (initialGameId == null || initialGameId!.isEmpty) return;
    state = state.copyWith(activeGameId: () => initialGameId);
    _listenToRound(initialGameId!);
    _listenToGame(initialGameId!);
    await _loadGameOwner(initialGameId!);
  }

  /// Handles the "Play" button.
  /// Decides whether to start a new round, or advance the current stage,
  /// then persists changes to Firestore.
  Future<void> handlePlayPressed(BuildContext context) async {
    // Prevent concurrent saves
    if (state.isSavingRound) return;

    // Require authentication before writing rounds
    final profile = _profile;
    if (profile.uid.isEmpty) {
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Please sign in before saving rounds.',
        context,
      );
      return;
    }

    bool createNewRound = false; // tracks if we just created a new round

    // If never dealt yet OR we’re at river, start a brand new round
    if (!state.hasDealt || state.stage == GameStage.river) {
      final started = await _startNewRound(context, profile);
      if (!started) return; // abort on failure (e.g., not enough cards)
      createNewRound = true;
    }
    // Otherwise progress through street sequence: preflop -> flop -> turn -> river
    else if (state.stage == GameStage.preflop) {
      // Reveal 3 cards (the flop) if not already revealed
      state = state.copyWith(
        revealedTableCards: state.revealedTableCards < 3
            ? 3
            : state.revealedTableCards,
        stage: GameStage.flop,
      );
    } else if (state.stage == GameStage.flop) {
      // Reveal 4th community card (turn)
      state = state.copyWith(revealedTableCards: 4, stage: GameStage.turn);
    } else if (state.stage == GameStage.turn) {
      // Reveal 5th community card (river)
      state = state.copyWith(revealedTableCards: 5, stage: GameStage.river);
    }

    // Persist round state (new or updated) to Firestore
    await _persistRound(
      context: context,
      createNewRound: createNewRound,
      profile: profile,
    );
  }

  /// Opens the Edit Game screen for the active game,
  /// verifying ownership and reloading owner data as needed.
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

    // Require sign-in to edit
    final profile = _profile;
    if (profile.uid.isEmpty) {
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Please sign in to edit game settings.',
        context,
      );
      return;
    }

    // Resolve owner id (from cache or fetch)
    final ownerId = state.gameOwnerId ?? await _loadGameOwner(gameId);
    if (ownerId == null) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'Owner information unavailable. Try again shortly.',
        context,
      );
      return;
    }

    // Only the owner may edit
    if (ownerId != profile.uid) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'Only the game owner can change settings.',
        context,
      );
      return;
    }

    // Navigate to edit screen. Returning a non-empty string indicates ownership transfer.
    final newOwnerId = await Navigator.of(context).push<String?>(
      MaterialPageRoute(builder: (_) => GameEditScreen(gameId: gameId)),
    );

    // Update local state if owner changed, otherwise refetch to be safe
    if (newOwnerId != null && newOwnerId.isNotEmpty) {
      state = state.copyWith(gameOwnerId: () => newOwnerId);
    } else {
      await _loadGameOwner(gameId);
    }
  }

  /// Confirm dialog for leaving a game.
  /// - Owners can only leave if they’re the last player (or have reassigned ownership).
  /// - On OK, triggers the server-side leave and returns true to allow pop.
  Future<bool> confirmExit(BuildContext context) async {
    if (state.isSavingRound) return false; // disallow leaving mid-save

    final profile = _profile;
    final isOwner = state.gameOwnerId == profile.uid;

    // Load current active players to decide if owner can leave
    final players = await _loadActivePlayers(
      profile: profile,
      context: context,
    );
    final canLeave = !isOwner || players.length <= 1;

    // Ask the user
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
                // Owner with multiple players must reassign first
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
    if (ok) await _leaveGameIfAny(); // issue server-side removal
    return ok;
  }

  /// Attach a live listener to the game document to keep owner in sync.
  Future<void> _listenToGame(String gameId) async {
    _gameListener?.cancel(); // avoid duplicate listeners
    final docRef = FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .doc(gameId);

    _gameListener = docRef.snapshots().listen((snapshot) {
      final data = snapshot.data();
      if (data == null) return;

      // Owner may be stored under FS_KEY_OWNER or legacy FS_KEY_CREATED_BY
      final ownerId =
          (data[FS_KEY_OWNER] as String?) ??
          (data[FS_KEY_CREATED_BY] as String?);
      if (ownerId == null) return;

      // Update only if changed (prevents unnecessary rebuilds)
      if (state.gameOwnerId != ownerId) {
        state = state.copyWith(gameOwnerId: () => ownerId);
      }
    });
  }

  /// Attach a live listener to the latest round subcollection for this game.
  /// Keeps table cards, player hands/meta, stage, roles, etc., in sync.
  void _listenToRound(String gameId) {
    final roundsRef = FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .doc(gameId)
        .collection(FS_SUBCOL_ROUNDS)
        .orderBy(FS_KEY_ROUND_NUMBER, descending: true) // latest round first
        .limit(1);

    _roundListener?.cancel(); // avoid stacking listeners
    _roundListener = roundsRef.snapshots().listen((snapshot) {
      if (snapshot.docs.isEmpty) return; // no rounds yet

      final doc = snapshot.docs.first;
      final data = doc.data();

      // Round number
      final roundNumber = _asInt(data[FS_KEY_ROUND_NUMBER], fallback: 0);

      // Parse table/community cards and count how many are revealed
      final rawCards = (data[FS_KEY_TABLE_CARDS] as List?) ?? [];
      final tableCards = rawCards
          .map((e) => PokerCard.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final revealedCount = rawCards.where((e) {
        final m = Map<String, dynamic>.from(e);
        return m[FS_KEY_CARD_REVEALED] == true;
      }).length;

      // Push table cards provider so widgets update
      _ref.read(tableCardProvider.notifier).replaceWith(tableCards);

      // Parse players list: meta + actual per-player card arrays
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

        // Who is this player?
        final playerId = (playerMap[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
        if (playerId.isEmpty) continue;

        // Build lightweight meta (id, name, chips)
        final displayName =
            (playerMap[FS_KEY_PLAYER_DISPLAY_NAME] as String?) ?? '';
        final chips = _asInt(playerMap[FS_KEY_CHIPS], fallback: 0);
        meta.add({
          FS_KEY_PLAYER_USER_ID: playerId,
          FS_KEY_PLAYER_DISPLAY_NAME: displayName,
          FS_KEY_CHIPS: chips,
        });
        // normalize chips in the map as well (ensure number type)
        playerMap[FS_KEY_CHIPS] = chips;

        // Parse this player's 2 hole cards if present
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

        // Index by userId for convenience
        roundHands[playerId] = parsedCards;
        if (playerId == myUid) myCards = parsedCards; // cache my cards
      }

      // Keep my hand provider in sync
      if (myCards != null) {
        _ref.read(playerHandProvider.notifier).replaceWith(myCards);
      }

      // Compute which cards remain in the deck after dealing
      final usedCards = <PokerCard>{};
      usedCards.addAll(tableCards);
      for (final cards in roundHands.values) {
        usedCards.addAll(cards);
      }

      final remainingDeck = startingCards
          .where((card) => !usedCards.contains(card))
          .toList();
      _ref.read(cardsProvider.notifier).replaceWith(remainingDeck);

      // Role indices (dealer/SB/BB/turn) as stored in round doc
      final dealerIndex = _asInt(data[FS_KEY_DEALER_INDEX], fallback: -1);
      final smallBlindIndex = _asInt(
        data[FS_KEY_SMALL_BLIND_INDEX],
        fallback: -1,
      );
      final bigBlindIndex = _asInt(data[FS_KEY_BIG_BLIND_INDEX], fallback: -1);
      final turnIndex = _asInt(data[FS_KEY_TURN_INDEX], fallback: -1);

      // Normalize chips for UI table list
      final players = List<Map<String, dynamic>>.from(
        data[FS_KEY_PLAYERS] ?? [],
      );
      for (final player in players) {
        player[FS_KEY_CHIPS] = _asInt(player[FS_KEY_CHIPS], fallback: 0);
      }

      // Attach readable role labels per player
      for (int i = 0; i < players.length; i++) {
        final isDealer = i == dealerIndex;
        final isSmallBlind = i == smallBlindIndex;
        final isBigBlind = i == bigBlindIndex;

        String role = '';
        if (isDealer && isSmallBlind) {
          // Heads-up: dealer is also SB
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

      // Push all derived state into the UI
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

  /// Coerces dynamic Firestore values into int safely.
  int _asInt(dynamic v, {int fallback = -1}) {
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  /// Fetch and cache owner for a given game.
  /// Returns the owner id or the existing state value on failure.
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
      // Non-fatal: leave current owner value
      return state.gameOwnerId;
    }
  }

  /// Server-side request to remove current user from the game’s player list.
  /// Silent failures are logged for debugging.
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

  /// Loads active players from the game document with sane fallbacks.
  /// - If reading fails, returns a stub including only the current user.
  /// - Ensures chip counts default at least to minBuyIn when unavailable.
  Future<List<Map<String, dynamic>>> _loadActivePlayers({
    required ProviderUserProfile profile,
    BuildContext? context,
  }) async {
    // Local fallback used when remote data is missing/unavailable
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
      // Load game root doc
      final doc = await FirebaseFirestore.instance
          .collection(FS_COL_GAMES)
          .doc(gameId)
          .get();

      final data = doc.data();
      if (data == null) return fallback;

      final rawPlayers = data[FS_KEY_PLAYERS];
      final activePlayers = <Map<String, dynamic>>[];

      // Load game-wide settings for defaults (like min buy-in)
      final gameSnap = await FirebaseFirestore.instance
          .collection(FS_COL_GAMES)
          .doc(gameId)
          .get();
      final gameData = gameSnap.data() ?? {};

      final int minBuyIn = _asInt(
        gameData[FS_KEY_GAME_MIN_BUY_IN],
        fallback: 0,
      );

      // Player list can be stored as List or Map; support both
      if (rawPlayers is List) {
        for (final value in rawPlayers) {
          if (value is! Map) continue;
          final entry = Map<String, dynamic>.from(
            value.cast<String, dynamic>(),
          );
          // Consider players active unless explicitly flagged false
          if (entry[FS_KEY_PLAYER_ACTIVE] != false &&
              entry.containsKey(FS_KEY_PLAYER_USER_ID)) {
            final chips = _asInt(entry[FS_KEY_CHIPS], fallback: minBuyIn);
            activePlayers.add({
              FS_KEY_PLAYER_USER_ID: entry[FS_KEY_PLAYER_USER_ID],
              FS_KEY_PLAYER_DISPLAY_NAME:
                  entry[FS_KEY_PLAYER_DISPLAY_NAME] ?? '',
              FS_KEY_CHIPS: chips,
            });
          }
        }
      } else if (rawPlayers is Map) {
        // Map keyed by playerId
        rawPlayers.forEach((key, value) {
          if (value is! Map) return;
          final entry = Map<String, dynamic>.from(
            value.cast<String, dynamic>(),
          );
          if (entry[FS_KEY_PLAYER_ACTIVE] != false) {
            final chips = _asInt(entry[FS_KEY_CHIPS], fallback: minBuyIn);
            activePlayers.add({
              FS_KEY_PLAYER_USER_ID: entry[FS_KEY_PLAYER_USER_ID] ?? key,
              FS_KEY_PLAYER_DISPLAY_NAME:
                  entry[FS_KEY_PLAYER_DISPLAY_NAME] ?? '',
              FS_KEY_CHIPS: chips,
            });
          }
        });
      } else {
        // Unexpected shape: return fallback
        return fallback;
      }

      // Ensure at least current profile is present
      return activePlayers.isEmpty ? fallback : activePlayers;
    } catch (_) {
      // Communicate non-fatal read error to the user if context is available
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

  /// Returns a deterministic ordering for players for dealing/roles:
  /// - Prefer previous round’s order (so dealer rotates predictably)
  /// - Next tie-breakers: display name, then uid
  List<Map<String, dynamic>> _orderPlayersForRound(
    List<Map<String, dynamic>> players,
  ) {
    if (players.length <= 1) {
      return List<Map<String, dynamic>>.from(players);
    }

    // Build order reference from last round (state.playersWithRoles)
    final lastOrder = state.playersWithRoles
        .map((p) => (p[FS_KEY_PLAYER_USER_ID] as String?) ?? '')
        .where((uid) => uid.isNotEmpty)
        .toList();

    final ordered = List<Map<String, dynamic>>.from(players);
    ordered.sort((a, b) {
      final uidA = (a[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
      final uidB = (b[FS_KEY_PLAYER_USER_ID] as String?) ?? '';

      // If we have last order, keep relative order vs that reference
      if (lastOrder.isNotEmpty) {
        final idxA = lastOrder.indexOf(uidA);
        final idxB = lastOrder.indexOf(uidB);
        if (idxA != idxB) {
          if (idxA == -1) return 1; // not found goes last
          if (idxB == -1) return -1;
          return idxA.compareTo(idxB);
        }
      }

      // Otherwise alphabetical by name, then by uid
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

  /// Creates a brand new round in local state:
  /// - Validates there are enough cards, reshuffles if needed
  /// - Clears old state, deals hole cards, populates table cards face down
  /// - Leaves persistence to [_persistRound]
  Future<bool> _startNewRound(
    BuildContext context,
    ProviderUserProfile profile,
  ) async {
    // Resolve active players and stable order
    final activePlayers = await _loadActivePlayers(
      profile: profile,
      context: context,
    );
    final orderedPlayers = _orderPlayersForRound(activePlayers);

    // Need 2 hole cards per player + 5 community
    final cardsNeeded = orderedPlayers.length * 2 + 5;

    // Ensure there are enough cards, otherwise reset deck once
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

    // Reset local round state
    _clear();
    state = state.copyWith(
      currentRoundPlayersMeta: orderedPlayers,
      currentRoundHands: {},
      hasDealt: true,
      revealedTableCards: 0,
      stage: GameStage.preflop,
      currentRoundId: () => null, // not persisted yet
    );

    // Deal 2 hole cards to each player from the in-memory deck
    final roundHands = <String, List<PokerCard>>{};
    for (final player in orderedPlayers) {
      final uid = (player[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
      if (uid.isEmpty) continue;
      final cards = <PokerCard>[];
      for (var i = 0; i < 2; i++) {
        final c = _takeRandomCard();
        if (c == null) return false; // ran out of cards unexpectedly
        cards.add(c);
      }
      roundHands[uid] = cards;
    }

    // Push local hands into state
    state = state.copyWith(currentRoundHands: roundHands);

    // Update my hand provider for UI
    final myCards = roundHands[profile.uid] ?? <PokerCard>[];
    _ref.read(playerHandProvider.notifier).replaceWith(myCards);

    // Pre-draw 5 community cards (they start hidden, reveal is controlled by stage)
    for (var i = 0; i < 5; i++) {
      final c = _takeRandomCard();
      if (c == null) return false;
      _ref.read(tableCardProvider.notifier).addCard(c);
    }

    return true;
  }

  /// Clears all local round-specific state and providers (my hand, table cards).
  void _clear() {
    _ref.read(playerHandProvider.notifier).reset();
    _ref.read(tableCardProvider.notifier).reset();
    state = state.copyWith(
      currentRoundPlayersMeta: const [],
      currentRoundHands: const {},
    );
  }

  /// Pops a uniformly random card out of the remaining deck provider.
  /// Returns null if the deck is empty (should not happen under normal flow).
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

  /// Writes round state to Firestore.
  /// - Creates a new game if needed
  /// - Creates a new round or updates the current one
  /// - Computes roles (dealer, SB, BB) based on effective round number
  /// - Persists stage, players payload (cards + chips), table cards w/ revealed flags
  Future<void> _persistRound({
    required BuildContext context,
    required bool createNewRound,
    required ProviderUserProfile profile,
  }) async {
    // Snapshot local providers at this instant
    final playerCards = List<PokerCard>.from(_ref.read(playerHandProvider));
    final tableCards = List<PokerCard>.from(_ref.read(tableCardProvider));

    // If nothing is on the table and I have no cards, nothing to persist
    if (playerCards.isEmpty && tableCards.isEmpty) return;

    state = state.copyWith(isSavingRound: true); // lock UI actions

    try {
      // Ensure we have a game id; if not, create one as owner
      var gameId = state.activeGameId;
      if (gameId == null) {
        final createdGameId = await DbGames.createGame(profile: profile);
        // Begin listening to the newly created game + rounds
        _listenToRound(createdGameId);
        _listenToGame(createdGameId);
        state = state.copyWith(
          activeGameId: () => createdGameId,
          gameOwnerId: () => profile.uid,
        );
        gameId = createdGameId;
      }

      // Merge my current hand into the round hands map
      final roundHands = Map<String, List<PokerCard>>.from(
        state.currentRoundHands,
      );
      roundHands[profile.uid] = List<PokerCard>.from(playerCards);

      // Ensure my meta exists in the meta list (id, name, chips)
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
                FS_KEY_CHIPS: 0, // chips will be normalized elsewhere
              },
            ];

      // Build lookup of chips by uid from meta
      final seen = <String>{};
      final playersPayload = <Map<String, dynamic>>[];
      final chipsLookup = <String, int>{};

      for (final meta in updatedMeta) {
        final metaUid = (meta[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
        if (metaUid.isEmpty) continue;
        chipsLookup[metaUid] = _asInt(meta[FS_KEY_CHIPS], fallback: 0);
      }

      // Primary pass: entries with metadata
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
          FS_KEY_BET_AMOUNT: 0, // initialize per-round bet field
          FS_KEY_CHIPS: chips,
          FS_KEY_PLAYER_CARDS: cards.map((c) => c.toJson()).toList(),
        });
      }

      // Secondary pass: any hands without meta (unlikely, but safe)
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

      // Ensure at least myself is persisted
      if (playersPayload.isEmpty) {
        playersPayload.add({
          FS_KEY_PLAYER_USER_ID: profile.uid,
          FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
          FS_KEY_CHIPS: chipsLookup[profile.uid] ?? 0,
          FS_KEY_PLAYER_CARDS: playerCards.map((c) => c.toJson()).toList(),
        });
      }

      // Table payload with reveal flags based on state.revealedTableCards
      final tablePayload = tableCards.asMap().entries.map((entry) {
        final card = entry.value;
        return {
          ...card.toJson(),
          FS_KEY_CARD_REVEALED: entry.key < state.revealedTableCards,
        };
      }).toList();

      // Compute roles for this round (dealer/SB/BB)
      final numPlayers = playersPayload.length;
      if (numPlayers == 0) {
        Snackbar.show(
          SnackbarDisplayType.SB_ERROR,
          'Cannot assign roles without players.',
          context,
        );
        return;
      }

      // If we’re updating the current round (not a new round), effective round
      // number is `nextRoundNumber - 1`. Otherwise use `nextRoundNumber`.
      final bool updatingExistingRound =
          !createNewRound &&
          state.currentRoundId != null &&
          state.nextRoundNumber > 1;
      final int effectiveRoundNumber = updatingExistingRound
          ? state.nextRoundNumber - 1
          : state.nextRoundNumber;

      // Dealer rotates each round by mod players
      final dealerIndex = (effectiveRoundNumber - 1) % numPlayers;

      // Heads-up exception: dealer is also small blind
      final bool twoPlayerTable = numPlayers == 2;

      // Small blind is next to dealer (or dealer themself in HU)
      final smallBlindIndex = numPlayers >= 2
          ? (twoPlayerTable ? dealerIndex : (effectiveRoundNumber) % numPlayers)
          : -1;

      // Big blind is next to small blind (or the other player in HU)
      final bigBlindIndex = numPlayers >= 2
          ? (twoPlayerTable
                ? (dealerIndex + 1) % numPlayers
                : numPlayers >= 3
                ? (effectiveRoundNumber + 1) % numPlayers
                : (effectiveRoundNumber) % numPlayers)
          : -1;

      // Turn starts at small blind by default
      state = state.copyWith(currentTurnIndex: smallBlindIndex);

      // Persist: either create a new round doc or update existing
      final stageString = gameStageToKey(state.stage);
      if (createNewRound || state.currentRoundId == null) {
        // Create new round doc with computed roles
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

        // Update local state to reference the new round and increment counter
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
        // Update existing round doc: stage, players, table, and turn
        await DbGames.updateRound(
          gameId: gameId,
          roundId: state.currentRoundId!,
          stage: stageString,
          players: playersPayload,
          tableCards: tablePayload,
          turnIndex: state.currentTurnIndex,
        );

        // Also update the server-side turn index (redundant but explicit)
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

      // Keep local caches in sync with the just-persisted payloads
      state = state.copyWith(
        currentRoundPlayersMeta: updatedMeta,
        currentRoundHands: roundHands,
      );
    } catch (e) {
      // Report any save error to the user
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Could not save round: $e',
        context,
      );
    } finally {
      // Always release the save lock
      state = state.copyWith(isSavingRound: false);
    }
  }

  /// Clean up listeners when this controller is disposed (screen closed).
  @override
  void dispose() {
    _roundListener?.cancel();
    _gameListener?.cancel();
    super.dispose();
  }

  /// Advance to the next player's turn (circularly) and sync server turn index.
  void nextTurn() {
    final players = state.currentRoundPlayersMeta;
    if (players.isEmpty) return;

    final gameId = state.activeGameId;
    final roundId = state.currentRoundId;
    if (gameId == null || roundId == null) return;

    // If no turn yet, start at index 0; otherwise increment mod length
    final currentIndex = state.currentTurnIndex;
    final base = currentIndex >= 0 ? currentIndex : -1;
    final nextIndex = (base + 1) % players.length;

    // Update local state
    state = state.copyWith(currentTurnIndex: nextIndex);

    // Persist server-side for other clients to observe
    DbGames.nextPlayerTurn(
      gameId: gameId,
      roundId: roundId,
      nextTurnIndex: nextIndex,
    );
  }

  /// Places a bet on behalf of a player.
  /// - Clamps bet to available chips
  /// - Updates local pot, per-player bets, and chips
  /// - Syncs Firestore round
  void placeBet(String playerId, int amount) {
    if (amount <= 0) return;

    // Prepare mutation: figure out actual bet (min(requested, available))
    final betUpdate = _prepareBetUpdate(playerId, amount);
    if (betUpdate == null) return;

    // Merge new bet with any previous amount for this player
    final currentBets = {...state.playerBets};
    final previousBet = currentBets[playerId] ?? 0;
    final betAmount = betUpdate.betAmount;
    currentBets[playerId] = previousBet + betAmount;

    // Recompute pot and current table bet (max of individual bets)
    final newPot = state.potAmount + betAmount;
    final newCurrentBet = currentBets.values.fold(0, (a, b) => a > b ? a : b);

    // Mirror bet amounts into the playersWithRoles payload for UI/serialization
    final playersWithBetAmounts = betUpdate.playersWithRoles.map((player) {
      final updated = Map<String, dynamic>.from(player);
      final uid = updated[FS_KEY_PLAYER_USER_ID] as String?;
      if (uid != null) {
        updated[FS_KEY_BET_AMOUNT] = currentBets[uid] ?? 0;
      }
      return updated;
    }).toList();

    // Commit local state updates
    state = state.copyWith(
      playersWithRoles: playersWithBetAmounts,
      currentRoundPlayersMeta: betUpdate.roundMeta,
      playerBets: currentBets,
      potAmount: newPot,
      currentBetAmount: newCurrentBet,
    );

    // Fire-and-forget: sync chips on the root game doc as well
    unawaited(_syncGamePlayerChips(playerId, betUpdate.remainingChips));

    // Persist the updated round for other clients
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

  /// Calculates a clamped bet update and returns:
  /// - actual bet amount placed
  /// - remaining chips
  /// - updated player arrays (playersWithRoles + roundMeta) with chips adjusted
  _BetUpdate? _prepareBetUpdate(String playerId, int requestedAmount) {
    // Work on copies to avoid in-place mutation before we commit
    final players = List<Map<String, dynamic>>.from(state.playersWithRoles);
    final meta = List<Map<String, dynamic>>.from(state.currentRoundPlayersMeta);

    // Determine how many chips are available for this player
    final available = _chipsForPlayer(playerId, players, meta);
    if (available == null || available <= 0) return null;

    // Clamp bet to available chips
    final betAmount = min(requestedAmount, available);
    if (betAmount <= 0) return null;
    final remaining = available - betAmount;

    // Apply remaining chips back into both lists so UI and persistence match
    _assignChips(players, playerId, remaining);
    _assignChips(meta, playerId, remaining);

    return _BetUpdate(
      betAmount: betAmount,
      remainingChips: remaining,
      playersWithRoles: players,
      roundMeta: meta,
    );
  }

  /// Finds chips for a player, preferring the playersWithRoles list,
  /// falling back to meta if necessary.
  int? _chipsForPlayer(
    String playerId,
    List<Map<String, dynamic>> players,
    List<Map<String, dynamic>> meta,
  ) {
    final fromPlayers = _chipsFromList(players, playerId);
    if (fromPlayers != null) return fromPlayers;
    return _chipsFromList(meta, playerId);
  }

  /// Helper to get a player's chips from a generic list of player maps.
  int? _chipsFromList(List<Map<String, dynamic>> list, String playerId) {
    for (int i = 0; i < list.length; i++) {
      final entry = list[i];
      if ((entry[FS_KEY_PLAYER_USER_ID] as String?) == playerId) {
        return _asInt(entry[FS_KEY_CHIPS], fallback: 0);
      }
    }
    return null;
  }

  /// Assigns a chip value to the player with [playerId] inside [list].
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

  /// Syncs a player's chips back to the game root doc for convenience.
  /// Attempts a dotted update path first (map form), falling back to list rewrite.
  Future<void> _syncGamePlayerChips(String playerId, int chips) async {
    final gameId = state.activeGameId;
    if (gameId == null) return;

    final gameRef = FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .doc(gameId);
    try {
      // If players are stored as a map keyed by userId, this succeeds
      await gameRef.update({'$FS_KEY_PLAYERS.$playerId.$FS_KEY_CHIPS': chips});
      return;
    } catch (_) {
      // If players are stored as a list, the dotted path will fail.
      // Fall back to fetch+rewrite list below.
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
      // Non-fatal: chips sync failed; UI is already updated locally
      debugPrint('Failed to sync player chips: $e');
    }
  }
}

/// Small value object representing a finalized bet mutation.
class _BetUpdate {
  const _BetUpdate({
    required this.betAmount,
    required this.remainingChips,
    required this.playersWithRoles,
    required this.roundMeta,
  });

  final int betAmount; // how much was actually bet (clamped)
  final int remainingChips; // chips left after placing the bet
  final List<Map<String, dynamic>> playersWithRoles; // updated UI/persist array
  final List<Map<String, dynamic>> roundMeta; // updated meta array
}
