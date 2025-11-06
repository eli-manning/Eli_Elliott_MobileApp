// -----------------------------------------------------------------------
// Filename: game.dart
// Original Author: Eli Manning
// Creation Date: 10/29/2025
// Copyright: (c) 2024 CSC322
// Description: This file contains the screen for a dummy home screen
//               history screen.

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////

// Flutter imports
import 'dart:async';
import 'dart:math';

// Flutter external package imports
import 'package:csc322_starter_app/models/card.dart';
import 'package:csc322_starter_app/providers/game_players.dart';
import 'package:csc322_starter_app/providers/table_cards.dart';
import 'package:csc322_starter_app/screens/general/active_games.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';

// App relative file imports
import '../../db_helpers/db_games.dart';
import '../../db_helpers/firestore_keys.dart';
import '../../main.dart';
import '../../providers/available_cards.dart';
import '../../providers/player_hand.dart';
import '../../providers/provider_user_profile.dart';
import '../../util/message_display/snackbar.dart';
import '../../widgets/cards/widget_poker_card.dart';

//////////////////////////////////////////////////////////////////////////
// ENUMS
//////////////////////////////////////////////////////////////////////////
enum GameStage { pregame, preflop, flop, turn, river }

//////////////////////////////////////////////////////////////////////////
// StateFUL widget which manages state. Simply initializes the state object.
//////////////////////////////////////////////////////////////////////////
class GameScreen extends ConsumerStatefulWidget {
  static const routeName = '/game';

  const GameScreen({super.key, this.initialGameId});

  final String? initialGameId;

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

//////////////////////////////////////////////////////////////////////////
// The actual STATE which is managed by the above widget.
//////////////////////////////////////////////////////////////////////////
class _GameScreenState extends ConsumerState<GameScreen> {
  // The "instance variables" managed in this state
  bool _isInit = true;
  final _random = Random();
  bool _hasDealt = false;
  int _revealedTableCards = 0;
  String? _activeGameId;
  String? _currentRoundId;
  GameStage _gameStage = GameStage.pregame;
  int _nextRoundNumber = 1;
  bool _isSavingRound = false;
  String? _lastSavedRoundId;

  StreamSubscription<DocumentSnapshot>? _gameListener;
  StreamSubscription<QuerySnapshot>? _roundListener;

  ////////////////////////////////////////////////////////////////
  // Runs the following code once upon initialization
  ////////////////////////////////////////////////////////////////
  @override
  void didChangeDependencies() {
    // If first time running this code, update provider settings
    if (_isInit) {
      _init();
      _isInit = false;
      super.didChangeDependencies();
    }
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _roundListener?.cancel();
    super.dispose();
  }

  ////////////////////////////////////////////////////////////////
  // Initializes state variables and resources
  ////////////////////////////////////////////////////////////////
  Future<void> _init() async {
    if (widget.initialGameId != null && widget.initialGameId!.isNotEmpty) {
      _activeGameId = widget.initialGameId;
      _listenToRound(_activeGameId!);
    }
  }

  void _drawRandomCard(String recipient) async {
    final deck = ref.read(cardsProvider);

    if (deck.isEmpty) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'No more cards in the deck!',
        context,
      );
      return;
    }

    final gameRef = FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .doc(_activeGameId);
    final gameSnap = await gameRef.get();

    if (!gameSnap.exists) return;
    final gameData = gameSnap.data();
    if (gameData == null) return;

    final roundsRef = gameRef
        .collection(FS_SUBCOL_ROUNDS)
        .orderBy(FS_KEY_ROUND_NUMBER, descending: true)
        .limit(1);

    final roundSnap = await roundsRef.get();
    if (roundSnap.docs.isEmpty) return;

    final roundDoc = roundSnap.docs.first;
    final roundRef = roundDoc.reference;
    final roundData = roundDoc.data();

    final roundPlayers = List<Map<String, dynamic>>.from(
      roundData[FS_KEY_PLAYERS] ?? [],
    );

    List activePlayers = await _getActivePlayers();

    final deckNotifier = ref.read(cardsProvider.notifier);

    if (recipient == 'table') {
      final index = _random.nextInt(deck.length);
      final drawnCard = deck[index];
      deckNotifier.removeCard(drawnCard);

      ref.read(tableCardProvider.notifier).addCard(drawnCard);

      await gameRef.update({
        'tableCards': FieldValue.arrayUnion([drawnCard.toJson()]),
      });
    } else if (recipient == 'player') {
      for (final activePlayer in activePlayers) {
        if (deck.isEmpty) break;

        final index = _random.nextInt(deck.length);
        final drawnCard = deck[index];
        deckNotifier.removeCard(drawnCard);

        final playerIndex = roundPlayers.indexWhere(
          (p) => p[FS_KEY_PLAYER_USER_ID] == activePlayer[FS_KEY_PLAYER_USER_ID],
        );
        
        if (playerIndex >= 0) {
          final cards = List<Map<String, dynamic>>.from(
            roundPlayers[playerIndex]['cards'] ?? [],
          );
          cards.add(drawnCard.toJson());
          roundPlayers[playerIndex]['cards'] = cards;
        }

        await roundRef.update({FS_KEY_PLAYERS: roundPlayers});
      }
    }
  }

  Future<List> _getActivePlayers() async {
    final gameRef = FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .doc(_activeGameId);
    final gameSnap = await gameRef.get();

    if (!gameSnap.exists) return [];
    final gameData = gameSnap.data();
    if (gameData == null) return [];

    final players = List<Map<String, dynamic>>.from(
      gameData[FS_KEY_PLAYERS] ?? [],
    );
    return players.where((p) => p[FS_KEY_PLAYER_ACTIVE] == true).toList();
  }

  void _resetGame() {
    ref.read(cardsProvider.notifier).resetDeck();
    ref.read(playerHandProvider.notifier).reset();
    ref.read(tableCardProvider.notifier).reset();

    setState(() {
      _hasDealt = false;
      _revealedTableCards = 0;
      _gameStage = GameStage.pregame;
    });
  }

  void _clear() {
    ref.read(playerHandProvider.notifier).reset();
    ref.read(tableCardProvider.notifier).reset();
  }

  void _dealCards(String recipient, int count) {
    for (int i = 0; i < count; i++) {
      _drawRandomCard(recipient);
    }
  }

  Future<void> _handlePlayPressed() async {
    if (_isSavingRound) {
      return;
    }

    final userProfile = ref.read(providerUserProfile);
    if (userProfile.uid.isEmpty) {
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Please sign in before saving rounds.',
        context,
      );
      return;
    }

    final deckCount = ref.read(cardsProvider).length;
    bool createNewRound = false;

    if (!_hasDealt || _gameStage == GameStage.river) {
      if (deckCount < 7) {
        Snackbar.show(
          SnackbarDisplayType.SB_INFO,
          'Reshuffling: not enough cards to deal a new hand.',
          context,
        );
        _resetGame();
        return;
      }

      _clear();
      _dealCards('player', 2);
      _dealCards('table', 5);

      setState(() {
        _hasDealt = true;
        _revealedTableCards = 0;
        _gameStage = GameStage.preflop;
      });
      createNewRound = true;
    } else if (_gameStage == GameStage.preflop) {
      setState(() {
        _revealedTableCards = 3;
        _gameStage = GameStage.flop;
      });
    } else if (_gameStage == GameStage.flop) {
      setState(() {
        _revealedTableCards = 4;
        _gameStage = GameStage.turn;
      });
    } else if (_gameStage == GameStage.turn) {
      setState(() {
        _revealedTableCards = 5;
        _gameStage = GameStage.river;
      });
    } else {
      return;
    }

    await _persistRound(createNewRound: createNewRound, profile: userProfile);
  }

  Future<void> _persistRound({
    required bool createNewRound,
    required ProviderUserProfile profile,
  }) async {
    final playerCards = List<PokerCard>.from(ref.read(playerHandProvider));
    final tableCards = List<PokerCard>.from(ref.read(tableCardProvider));

    if (playerCards.isEmpty && tableCards.isEmpty) {
      return;
    }

    setState(() {
      _isSavingRound = true;
    });

    try {
      var gameId = _activeGameId;
      if (gameId == null) {
        gameId = await DbGames.createGame(profile: profile);
        _activeGameId = gameId;
      }

      final playersPayload = [
        {
          FS_KEY_PLAYER_USER_ID: profile.uid,
          FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
          FS_KEY_PLAYER_CARDS: playerCards
              .map((card) => card.toJson())
              .toList(),
        },
      ];

      final tablePayload = tableCards.asMap().entries.map((entry) {
        final card = entry.value;
        return {
          ...card.toJson(),
          FS_KEY_CARD_REVEALED: entry.key < _revealedTableCards,
        };
      }).toList();

      final stageString = _stageToString(_gameStage);

      if (createNewRound || _currentRoundId == null) {
        final roundId = await DbGames.addRound(
          gameId: gameId,
          roundNumber: _nextRoundNumber,
          stage: stageString,
          players: playersPayload,
          tableCards: tablePayload,
        );

        setState(() {
          _currentRoundId = roundId;
          _lastSavedRoundId = roundId;
          _nextRoundNumber++;
        });

        Snackbar.show(
          SnackbarDisplayType.SB_SUCCESS,
          'Started round ${_nextRoundNumber - 1} for game $gameId.',
          context,
        );
      } else {
        await DbGames.updateRound(
          gameId: gameId,
          roundId: _currentRoundId!,
          stage: stageString,
          players: playersPayload,
          tableCards: tablePayload,
        );

        Snackbar.show(
          SnackbarDisplayType.SB_INFO,
          'Updated round ${_nextRoundNumber - 1} to stage ${_stageToDisplay(_gameStage)}.',
          context,
        );

        setState(() {
          _lastSavedRoundId = _currentRoundId;
        });
      }
    } catch (e) {
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Could not save round: $e',
        context,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingRound = false;
        });
      }
    }
  }

  String _stageToString(GameStage stage) {
    switch (stage) {
      case GameStage.pregame:
        return 'pregame';
      case GameStage.preflop:
        return 'preflop';
      case GameStage.flop:
        return 'flop';
      case GameStage.turn:
        return 'turn';
      case GameStage.river:
        return 'river';
    }
  }

  String _stageToDisplay(GameStage stage) {
    final stageString = _stageToString(stage);
    if (stageString.isEmpty) {
      return '';
    }
    return stageString[0].toUpperCase() + stageString.substring(1);
  }

  GameStage _stringToStage(String? stageString) {
    switch (stageString) {
      case 'pregame':
        return GameStage.pregame;
      case 'preflop':
        return GameStage.preflop;
      case 'flop':
        return GameStage.flop;
      case 'turn':
        return GameStage.turn;
      case 'river':
        return GameStage.river;
      default:
        return GameStage.pregame; // fallback
    }
  }

  void _listenToRound(String gameId) {
    final roundsRef = FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .doc(gameId)
        .collection(FS_SUBCOL_ROUNDS)
        .orderBy(FS_KEY_ROUND_NUMBER, descending: true)
        .limit(1);

    _roundListener = roundsRef.snapshots().listen((snapshot) {
      if (snapshot.docs.isEmpty) return;

      final doc = snapshot.docs.first;
      final data = doc.data();
      if (data == null) return;

      // Build cards first
      final rawCards = (data[FS_KEY_TABLE_CARDS] as List?) ?? [];
      final tableCards = rawCards
          .map((e) => PokerCard.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final revealedCount = rawCards.where((e) {
        final m = Map<String, dynamic>.from(e);
        return m[FS_KEY_CARD_REVEALED] == true;
      }).length;

      setState(() {
        _gameStage = _stringToStage(data[FS_KEY_ROUND_STAGE]);
        _revealedTableCards = revealedCount; // <- use derived count
        _currentRoundId = doc.id;
      });

      ref.read(tableCardProvider.notifier).replaceWith(tableCards);

      // Update the current player's hand
      final uid = ref.read(providerUserProfile).uid;
      final players = (data[FS_KEY_PLAYERS] as List?) ?? [];
      final me = players.cast<Map<String, dynamic>>().firstWhere(
        (p) => p[FS_KEY_PLAYER_USER_ID] == uid,
        orElse: () => {},
      );

      if (me.isNotEmpty) {
        final myCards = (me['cards'] as List)
            .map((e) => PokerCard.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        ref.read(playerHandProvider.notifier).replaceWith(myCards);
      }
    });
  }

  Future<void> _leaveGameIfAny() async {
    final gid = _activeGameId;
    if ((gid == null) || gid.isEmpty) return;
    final uid = ref.read(providerUserProfile).uid;
    if (uid.isEmpty) return;
    try {
      await DbGames.leaveGame(gameId: gid, userId: uid);
    } catch (e) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'Coult not update game membership: $e',
        context,
      );
    }
  }

  Future<bool> _confirmExit() async {
    if (_isSavingRound) return false;
    // final hasProgress = _hasDealt || _revealedTableCards > 0;
    // if (!hasProgress) return true;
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
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    final ok = result ?? false;
    if (ok) {
      await _leaveGameIfAny();
    }
    return ok;
  }

  //////////////////////////////////////////////////////////////////////////
  // Primary Flutter method overridden which describes the layout and bindings for this widget.
  //////////////////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    final deck = ref.watch(cardsProvider);
    final hand = ref.watch(playerHandProvider);
    final table = ref.watch(tableCardProvider);

    // Return the scaffold
    return WillPopScope(
      onWillPop: _confirmExit,
      child: Scaffold(
        floatingActionButton: FloatingActionButton(
          shape: ShapeBorder.lerp(CircleBorder(), StadiumBorder(), 0.5),
          onPressed: _isSavingRound ? null : () => _handlePlayPressed(),
          splashColor: Theme.of(context).primaryColor,
          child: _isSavingRound
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(FontAwesomeIcons.play),
        ),
        appBar: AppBar(
          leading: IconButton(
            icon: const BackButtonIcon(),
            onPressed: () async {
              if (await _confirmExit()) {
                // Use GoRouter back navigation
                if (context.canPop()) {
                  context.pop();
                } else {
                  // Fallback: go home if this was entered via .go()
                  context.go(ActiveGamesScreen.routeName);
                }
              }
            },
          ),
          title: Text('${_stageToDisplay(_gameStage)}'),
          actions: [
            IconButton(
              onPressed: _resetGame,
              icon: Icon(FontAwesomeIcons.rotate),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Deck has ${deck.length} cards remaining',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Current stage: ${_stageToDisplay(_gameStage)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (_activeGameId != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Active game: $_activeGameId',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Next round #: $_nextRoundNumber',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (_lastSavedRoundId != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Last saved round id: $_lastSavedRoundId',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Table cards (${table.length}):',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: WidgetPokerCard.emphasizedHeight + 16,
                child: table.isEmpty
                    ? Center(
                        child: Text(
                          'No cards on the table yet.',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: table.length,
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        separatorBuilder: (_, __) => const SizedBox(width: 2),
                        itemBuilder: (context, index) {
                          final card = table[index];
                          return Center(
                            child: WidgetPokerCard(
                              card: card,
                              width: WidgetPokerCard.emphasizedWidth,
                              height: WidgetPokerCard.emphasizedHeight,
                              faceDown: index >= _revealedTableCards,
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                'Current hand (${hand.length}):',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: WidgetPokerCard.emphasizedHeight + 16,
                child: hand.isEmpty
                    ? Center(
                        child: Text(
                          'No cards drawn yet.',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: hand.length,
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        separatorBuilder: (_, __) => const SizedBox(width: 2),
                        itemBuilder: (context, index) {
                          final card = hand[index];
                          return Center(
                            child: WidgetPokerCard(
                              card: card,
                              width: WidgetPokerCard.emphasizedWidth,
                              height: WidgetPokerCard.emphasizedHeight,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
