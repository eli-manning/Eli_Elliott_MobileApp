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
import 'package:poker_solver/hand.dart';

import '../models/game_stage.dart';
import '../models/game_view_state.dart';

part 'game_controller_init.dart';
part 'game_controller_players.dart';
part 'game_controller_rounds.dart';
part 'game_controller_betting.dart';
part 'game_controller_showdown.dart';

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

  // Safe wrappers so helper functions can read/write state without touching the
  // protected `state` member directly.
  GameViewState get viewState => state;
  void setViewState(GameViewState newState) => state = newState;
  void updateViewState(GameViewState Function(GameViewState) updater) {
    state = updater(state);
  }

  /// Initial bootstrapping for an existing game id:
  /// - set activeGameId into state
  /// - wire up listeners to rounds and game doc
  /// - fetch and cache owner id
  Future<void> _init() => initController(this);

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

    bool createNewRound =
        state.currentRoundId == null; // default to creating only if needed

    // If never dealt yet, start a brand new round
    if (!state.hasDealt) {
      final started = await _startNewRound(context, profile);
      if (!started) return; // abort on failure (e.g., not enough cards)
    }
    // River completed → open a NEW empty pregame round (do NOT overwrite the finished round)
    else if (state.stage == GameStage.river ||
        state.stage == GameStage.showdown) {
      // mark pregame in local state so _persistRound creates a new empty round
      if (state.stage == GameStage.river) {
        await showdown(controller: this);
        await Future.delayed(const Duration(seconds: 7));
      }
      state = state.copyWith(
        stage: GameStage.pregame,
        hasDealt: false,
        revealedTableCards: 0,
        currentTurnIndex: -1,
        turnsRemaining: 0,
      );

      await persistRound(
        controller: this,
        context: context,
        createNewRound: true,
        profile: profile,
      );
      _clear(); // clear local providers after we opened the empty pregame round
      await _refreshPregamePlayers();
      return; // nothing else to do
    }
    // Otherwise progress through street sequence: preflop -> flop -> turn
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
    await persistRound(
      controller: this,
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
    final activePlayers = players
        .where((p) => p[FS_KEY_PLAYER_ACTIVE] != false)
        .toList();
    final canLeave = (!isOwner || activePlayers.length <= 1) &&
        state.stage == GameStage.pregame;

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
                if(state.stage != GameStage.pregame){
                  Snackbar.show(
                    SnackbarDisplayType.SB_WARNING,
                    'You can only leave the game between rounds.',
                    context,
                  );
                } else{
                  Snackbar.show(
                    SnackbarDisplayType.SB_WARNING,
                    'Please assign a new owner before leaving the game.',
                    context,
                  );
                }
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
  Future<void> _listenToGame(String gameId) => attachGameListener(this, gameId);

  /// Attach a live listener to the latest round subcollection for this game.
  /// Keeps table cards, player hands/meta, stage, roles, etc., in sync.
  void _listenToRound(String gameId) => attachRoundListener(this, gameId);

  /// Coerces dynamic Firestore values into int safely.
  int _asInt(dynamic v, {int fallback = -1}) =>
      parseToInt(v, fallback: fallback);

  /// Fetch and cache owner for a given game.
  /// Returns the owner id or the existing state value on failure.
  Future<String?> _loadGameOwner(String gameId) => fetchGameOwner(this, gameId);

  /// Server-side request to remove current user from the game’s player list.
  Future<void> _leaveGameIfAny() => leaveGameIfNeeded(this);

  /// Loads active players from the game document with sane fallbacks.
  Future<List<Map<String, dynamic>>> _loadActivePlayers({
    required ProviderUserProfile profile,
    BuildContext? context,
  }) =>
      fetchActivePlayers(controller: this, profile: profile, context: context);

  Future<void> _refreshPregamePlayers() async {
    if (state.stage != GameStage.pregame || state.hasDealt) return;
    final players = await _loadActivePlayers(profile: _profile);
    if (state.stage != GameStage.pregame || state.hasDealt) return;
    setViewState(
      state.copyWith(
        currentRoundPlayersMeta: List<Map<String, dynamic>>.from(players),
      ),
    );
  }

  /// Creates a brand new round in local state:
  /// - Validates there are enough cards, reshuffles if needed
  /// - Clears old state, deals hole cards, populates table cards face down
  /// - Leaves persistence to [_persistRound]
  Future<bool> _startNewRound(
    BuildContext context,
    ProviderUserProfile profile,
  ) => startNewRound(controller: this, context: context, profile: profile);

  /// Clears all local round-specific state and providers (my hand, table cards).
  void _clear() {
    _ref.read(playerHandProvider.notifier).reset();
    _ref.read(tableCardProvider.notifier).reset();
    state = state.copyWith(
      currentRoundPlayersMeta: const [],
      currentRoundHands: const {},
      playerBets: const {},
      currentBetAmount: 0,
      potAmount: 0,
      showdownResults: const [],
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
  }) => persistRound(
    controller: this,
    context: context,
    createNewRound: createNewRound,
    profile: profile,
  );

  /// Clean up listeners when this controller is disposed (screen closed).
  @override
  void dispose() {
    _roundListener?.cancel();
    _gameListener?.cancel();
    super.dispose();
  }

  /// Advance to the next player's turn (circularly) and sync server turn index.
  Future<void> nextTurn(BuildContext context) async {
    await advanceTurn(this, context);
  }

  /// Places a bet on behalf of a player.
  /// - Clamps bet to available chips
  /// - Updates local pot, per-player bets, and chips
  /// - Syncs Firestore round
  Future<void> placeBet(
    BuildContext context,
    String playerId,
    int amount,
  ) async {
    await handleBet(this, playerId, amount);
    await advanceTurn(this, context);
  }

  Future<void> fold(BuildContext context, int turnIndex) async {
    await handleFold(this, turnIndex, context);
    await advanceTurn(this, context);
  }

  Future<void> check(BuildContext context, int turnIndex) async {
    await advanceTurn(this, context);
  }

  Future<void> call(BuildContext context, String playerId) async {
    await handleCall(this, playerId);
    await advanceTurn(this, context);
  }
  Future<void> buyBackIn(String gameId, ProviderUserProfile player) async {
    await DbGames.buyPlayerBackIn(gameId: gameId, player: player);
  }
}
