// -----------------------------------------------------------------------
// Filename: game.dart
// Original Author: Eli Manning
// Creation Date: 10/29/2025
// Description: Poker round screen. Deals locally, persists once per press.
// -----------------------------------------------------------------------

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////

// Dart / Flutter
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

// Packages
import 'package:csc322_starter_app/data/initial_cards.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

// App
import 'package:csc322_starter_app/models/card.dart';
import 'package:csc322_starter_app/providers/table_cards.dart';
import 'package:csc322_starter_app/screens/general/active_games.dart';
import 'edit_game.dart';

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
// Widget
//////////////////////////////////////////////////////////////////////////
class GameScreen extends ConsumerStatefulWidget {
  static const routeName = '/game';
  const GameScreen({super.key, this.initialGameId});

  final String? initialGameId;

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

//////////////////////////////////////////////////////////////////////////
// State
//////////////////////////////////////////////////////////////////////////
class _GameScreenState extends ConsumerState<GameScreen> {
  // Core state
  bool _isInit = true;
  final _random = Random();

  bool _hasDealt = false;
  int _revealedTableCards = 0;
  String? _activeGameId;
  String? _gameOwnerId;
  String? _currentRoundId;
  GameStage _gameStage = GameStage.pregame;
  List<Map<String, dynamic>> _playersWithRoles = [];

  // Persistence helpers
  int _nextRoundNumber = 1;
  bool _isSavingRound = false;
  String? _lastSavedRoundId;

  // Round assembly (multi-player)
  List<Map<String, dynamic>> _currentRoundPlayersMeta = [];
  final Map<String, List<PokerCard>> _currentRoundHands = {};

  // Listeners
  StreamSubscription<QuerySnapshot>? _roundListener;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _gameListener;

  ////////////////////////////////////////////////////////////////
  // Lifecycle
  ////////////////////////////////////////////////////////////////
  @override
  void didChangeDependencies() {
    if (_isInit) {
      _init();
      _isInit = false;
      super.didChangeDependencies();
    }
  }

  @override
  void dispose() {
    _roundListener?.cancel();
    _gameListener?.cancel();
    super.dispose();
  }

  ////////////////////////////////////////////////////////////////
  // Init
  ////////////////////////////////////////////////////////////////
  Future<void> _init() async {
    final initialId = widget.initialGameId;
    if (initialId != null && initialId.isNotEmpty) {
      _activeGameId = initialId;
      _listenToRound(initialId);
      _listenToGame(initialId);
      await _loadGameOwner(initialId);
    }
  }

  Future<String?> _loadGameOwner(String gameId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection(FS_COL_GAMES)
          .doc(gameId)
          .get();
      final data = doc.data();
      if (data == null) return null;
      final ownerId =
          (data[FS_KEY_OWNER] as String?) ??
          (data[FS_KEY_CREATED_BY] as String?);
      if (ownerId == null) return null;

      if (mounted) {
        if (_gameOwnerId != ownerId) {
          setState(() => _gameOwnerId = ownerId);
        }
      } else {
        _gameOwnerId = ownerId;
      }

      return ownerId;
    } catch (_) {
      // Owner data is best-effort; ignore failures.
      return _gameOwnerId;
    }
  }

  void _listenToGame(String gameId) {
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
      if (!mounted) {
        _gameOwnerId = ownerId;
        return;
      }
      if (_gameOwnerId != ownerId) {
        setState(() => _gameOwnerId = ownerId);
      }
    });
  }

  ////////////////////////////////////////////////////////////////
  // Dealing helpers (local-only)
  ////////////////////////////////////////////////////////////////
  PokerCard? _takeRandomCard() {
    final deck = ref.read(cardsProvider);
    if (deck.isEmpty) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'No more cards in the deck!',
        context,
      );
      return null;
    }
    final index = _random.nextInt(deck.length);
    final drawnCard = deck[index];
    ref.read(cardsProvider.notifier).removeCard(drawnCard);
    return drawnCard;
  }

  // Robust: accept FS_KEY_PLAYERS as List<Map> or Map<userId, Map>
  Future<List<Map<String, dynamic>>> _loadActivePlayers(
    ProviderUserProfile profile,
  ) async {
    final fallback = [
      {
        FS_KEY_PLAYER_USER_ID: profile.uid,
        FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
      },
    ];

    final gameId = _activeGameId;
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

      if (rawPlayers is List) {
        for (final value in rawPlayers) {
          if (value is! Map) continue;
          final entry = Map<String, dynamic>.from(
            value.cast<String, dynamic>(),
          );
          if (entry[FS_KEY_PLAYER_ACTIVE] != false &&
              entry.containsKey(FS_KEY_PLAYER_USER_ID)) {
            activePlayers.add({
              FS_KEY_PLAYER_USER_ID: entry[FS_KEY_PLAYER_USER_ID],
              FS_KEY_PLAYER_DISPLAY_NAME:
                  entry[FS_KEY_PLAYER_DISPLAY_NAME] ?? '',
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
            activePlayers.add({
              FS_KEY_PLAYER_USER_ID: entry[FS_KEY_PLAYER_USER_ID] ?? key,
              FS_KEY_PLAYER_DISPLAY_NAME:
                  entry[FS_KEY_PLAYER_DISPLAY_NAME] ?? '',
            });
          }
        });
      } else {
        // Unknown shape
        return fallback;
      }

      return activePlayers.isEmpty ? fallback : activePlayers;
    } catch (_) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'Unable to load players for this game. Using local data.',
        context,
      );
      return fallback;
    }
  }

  List<Map<String, dynamic>> _orderPlayersForRound(
    List<Map<String, dynamic>> players,
  ) {
    if (players.length <= 1) {
      return List<Map<String, dynamic>>.from(players);
    }

    final lastOrder = _playersWithRoles
        .map(
          (p) => (p[FS_KEY_PLAYER_USER_ID] as String?) ?? '',
        )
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

      final nameA =
          ((a[FS_KEY_PLAYER_DISPLAY_NAME] as String?) ?? '').toLowerCase();
      final nameB =
          ((b[FS_KEY_PLAYER_DISPLAY_NAME] as String?) ?? '').toLowerCase();
      final nameCompare = nameA.compareTo(nameB);
      if (nameCompare != 0) return nameCompare;
      return uidA.compareTo(uidB);
    });

    return ordered;
  }

  // Start a fresh round: deal to all active players (2 each) + draw 5 table cards locally.
  Future<bool> _startNewRound(ProviderUserProfile profile) async {
    final activePlayers = await _loadActivePlayers(profile);
    final orderedPlayers = _orderPlayersForRound(activePlayers);
    final cardsNeeded = orderedPlayers.length * 2 + 5;

    var deckCount = ref.read(cardsProvider).length;
    if (deckCount < cardsNeeded) {
      Snackbar.show(
        SnackbarDisplayType.SB_INFO,
        'Reshuffling: not enough cards to deal a new hand.',
        context,
      );
      ref.read(cardsProvider.notifier).resetDeck();
      deckCount = ref.read(cardsProvider).length;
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
    _currentRoundPlayersMeta = List<Map<String, dynamic>>.from(orderedPlayers);
    _currentRoundHands.clear();

    // 2 cards each
    for (final player in _currentRoundPlayersMeta) {
      final uid = (player[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
      if (uid.isEmpty) continue;
      final cards = <PokerCard>[];
      for (var i = 0; i < 2; i++) {
        final c = _takeRandomCard();
        if (c == null) return false;
        cards.add(c);
      }
      _currentRoundHands[uid] = cards;
    }

    // Update my hand locally
    final myCards = _currentRoundHands[profile.uid] ?? <PokerCard>[];
    ref.read(playerHandProvider.notifier).replaceWith(myCards);

    // 5 table cards locally
    for (var i = 0; i < 5; i++) {
      final c = _takeRandomCard();
      if (c == null) return false;
      ref.read(tableCardProvider.notifier).addCard(c);
    }

    setState(() {
      _hasDealt = true;
      _revealedTableCards = 0;
      _gameStage = GameStage.preflop;
      _currentRoundId = null; // next persist will create a round
    });

    return true;
  }

  void _clear() {
    ref.read(playerHandProvider.notifier).reset();
    ref.read(tableCardProvider.notifier).reset();
    _currentRoundPlayersMeta = [];
    _currentRoundHands.clear();
  }

  ////////////////////////////////////////////////////////////////
  // User action
  ////////////////////////////////////////////////////////////////
  Future<void> _editGame() async {
    final gameId = _activeGameId;
    if (gameId == null) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'No active game to edit.',
        context,
      );
      return;
    }

    final profile = ref.read(providerUserProfile);
    if (profile.uid.isEmpty) {
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Please sign in to edit game settings.',
        context,
      );
      return;
    }

    final ownerId = _gameOwnerId ?? await _loadGameOwner(gameId);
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

    if (!mounted) return;

    if (newOwnerId != null && newOwnerId.isNotEmpty) {
      setState(() => _gameOwnerId = newOwnerId);
    } else {
      await _loadGameOwner(gameId);
    }
  }

  Future<void> _handlePlayPressed() async {
    if (_isSavingRound) return;

    final userProfile = ref.read(providerUserProfile);
    if (userProfile.uid.isEmpty) {
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Please sign in before saving rounds.',
        context,
      );
      return;
    }

    bool createNewRound = false;

    if (!_hasDealt || _gameStage == GameStage.river) {
      final started = await _startNewRound(userProfile);
      if (!started) return;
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

  ////////////////////////////////////////////////////////////////
  // Persistence (single source of truth)
  ////////////////////////////////////////////////////////////////
  Future<void> _persistRound({
    required bool createNewRound,
    required ProviderUserProfile profile,
  }) async {
    final playerCards = List<PokerCard>.from(ref.read(playerHandProvider));
    final tableCards = List<PokerCard>.from(ref.read(tableCardProvider));

    if (playerCards.isEmpty && tableCards.isEmpty) return;

    setState(() => _isSavingRound = true);

    try {
      var gameId = _activeGameId;
      if (gameId == null) {
        final createdGameId = await DbGames.createGame(profile: profile);
        _roundListener?.cancel();
        _listenToRound(createdGameId);
        _listenToGame(createdGameId);
        if (mounted) {
          setState(() {
            _activeGameId = createdGameId;
            _gameOwnerId = profile.uid;
          });
        } else {
          _activeGameId = createdGameId;
          _gameOwnerId = profile.uid;
        }
        gameId = createdGameId;
      }

      // Ensure my hand is captured for this persist
      _currentRoundHands[profile.uid] = List<PokerCard>.from(playerCards);

      // Ensure my meta exists
      final hasProfileMeta = _currentRoundPlayersMeta.any(
        (p) => p[FS_KEY_PLAYER_USER_ID] == profile.uid,
      );
      if (!hasProfileMeta) {
        _currentRoundPlayersMeta = [
          ..._currentRoundPlayersMeta,
          {
            FS_KEY_PLAYER_USER_ID: profile.uid,
            FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
          },
        ];
      }

      // Build players payload
      final seen = <String>{};
      final playersPayload = <Map<String, dynamic>>[];

      for (final p in _currentRoundPlayersMeta) {
        final uid = (p[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
        if (uid.isEmpty || seen.contains(uid)) continue;
        seen.add(uid);

        final displayName = (p[FS_KEY_PLAYER_DISPLAY_NAME] as String?) ?? '';
        final cards = _currentRoundHands[uid] ?? <PokerCard>[];

        playersPayload.add({
          FS_KEY_PLAYER_USER_ID: uid,
          FS_KEY_PLAYER_DISPLAY_NAME: displayName,
          FS_KEY_PLAYER_CARDS: cards.map((c) => c.toJson()).toList(),
        });
      }

      // Include any hands missing from meta (safety)
      for (final e in _currentRoundHands.entries) {
        if (seen.contains(e.key)) continue;
        playersPayload.add({
          FS_KEY_PLAYER_USER_ID: e.key,
          FS_KEY_PLAYER_DISPLAY_NAME: e.key == profile.uid
              ? profile.wholeName
              : '',
          FS_KEY_PLAYER_CARDS: e.value.map((c) => c.toJson()).toList(),
        });
      }

      if (playersPayload.isEmpty) {
        playersPayload.add({
          FS_KEY_PLAYER_USER_ID: profile.uid,
          FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
          FS_KEY_PLAYER_CARDS: playerCards.map((c) => c.toJson()).toList(),
        });
      }

      final tablePayload = tableCards.asMap().entries.map((entry) {
        final card = entry.value;
        return {
          ...card.toJson(),
          FS_KEY_CARD_REVEALED: entry.key < _revealedTableCards,
        };
      }).toList();

      final stageString = _stageToString(_gameStage);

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
          !createNewRound && _currentRoundId != null && _nextRoundNumber > 1;
      final int effectiveRoundNumber =
          updatingExistingRound ? _nextRoundNumber - 1 : _nextRoundNumber;

      final dealerIndex = (effectiveRoundNumber - 1) % numPlayers;
      final bool twoPlayerTable = numPlayers == 2;
      final smallBlindIndex = numPlayers >= 2
          ? (twoPlayerTable
              ? dealerIndex
              : (effectiveRoundNumber) % numPlayers)
          : -1;
      final bigBlindIndex = numPlayers >= 2
          ? (twoPlayerTable
              ? (dealerIndex + 1) % numPlayers
              : numPlayers >= 3
                  ? (effectiveRoundNumber + 1) % numPlayers
                  : (effectiveRoundNumber) % numPlayers)
          : -1;

      if (createNewRound || _currentRoundId == null) {
        final roundId = await DbGames.addRound(
          gameId: gameId,
          roundNumber: _nextRoundNumber,
          stage: stageString,
          players: playersPayload,
          tableCards: tablePayload,
          dealerIndex: dealerIndex,
          smallBlindIndex: smallBlindIndex,
          bigBlindIndex: bigBlindIndex,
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
        setState(() => _lastSavedRoundId = _currentRoundId);
        Snackbar.show(
          SnackbarDisplayType.SB_INFO,
          'Updated round ${_nextRoundNumber - 1} to stage ${_stageToDisplay(_gameStage)}.',
          context,
        );
      }
    } catch (e) {
      Snackbar.show(
        SnackbarDisplayType.SB_ERROR,
        'Could not save round: $e',
        context,
      );
    } finally {
      if (mounted) setState(() => _isSavingRound = false);
    }
  }

  ////////////////////////////////////////////////////////////////
  // Firestore listener
  ////////////////////////////////////////////////////////////////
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
      final roundNumber = (data[FS_KEY_ROUND_NUMBER] as num?)?.toInt() ?? 0;

      // Table cards
      final rawCards = (data[FS_KEY_TABLE_CARDS] as List?) ?? [];
      final tableCards = rawCards
          .map((e) => PokerCard.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final revealedCount = rawCards.where((e) {
        final m = Map<String, dynamic>.from(e);
        return m[FS_KEY_CARD_REVEALED] == true;
      }).length;

      ref.read(tableCardProvider.notifier).replaceWith(tableCards);

      // Players
      final playersData = (data[FS_KEY_PLAYERS] as List?) ?? [];
      final meta = <Map<String, dynamic>>[];
      final roundHands = <String, List<PokerCard>>{};
      List<PokerCard>? myCards;

      final myUid = ref.read(providerUserProfile).uid;

      for (final entry in playersData) {
        if (entry is! Map) continue;
        final playerMap = Map<String, dynamic>.from(
          entry.cast<String, dynamic>(),
        );

        final playerId = (playerMap[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
        if (playerId.isEmpty) continue;

        final displayName =
            (playerMap[FS_KEY_PLAYER_DISPLAY_NAME] as String?) ?? '';
        meta.add({
          FS_KEY_PLAYER_USER_ID: playerId,
          FS_KEY_PLAYER_DISPLAY_NAME: displayName,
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

      if (myCards != null) {
        ref.read(playerHandProvider.notifier).replaceWith(myCards);
      }

      final usedCards = <PokerCard>{};
      usedCards.addAll(tableCards);
      for (final cards in roundHands.values) {
        usedCards.addAll(cards);
      }

      final remainingDeck = startingCards
          .where((card) => !usedCards.contains(card))
          .toList();
      ref.read(cardsProvider.notifier).replaceWith(remainingDeck);

      _currentRoundHands
        ..clear()
        ..addAll(roundHands);

      final dealerIndex = data[FS_KEY_DEALER_INDEX] ?? -1;
      final smallBlindIndex = data[FS_KEY_SMALL_BLIND_INDEX] ?? -1;
      final bigBlindIndex = data[FS_KEY_BIG_BLIND_INDEX] ?? -1;

      final players = List<Map<String, dynamic>>.from(
        data[FS_KEY_PLAYERS] ?? [],
      );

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

      setState(() {
        _playersWithRoles = players;
        _gameStage = _stringToStage(data[FS_KEY_ROUND_STAGE]);
        _revealedTableCards = revealedCount;
        _currentRoundId = doc.id;
        _currentRoundPlayersMeta = meta;
        _hasDealt = roundHands.isNotEmpty;
        _nextRoundNumber = max(roundNumber + 1, 1);
      });
    });
  }

  ////////////////////////////////////////////////////////////////
  // Leave game helper
  ////////////////////////////////////////////////////////////////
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
    final profile = ref.watch(providerUserProfile);
    final isOwner = _gameOwnerId == profile.uid;

    if (_isSavingRound) return false;

    final players = await _loadActivePlayers(profile);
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

  ////////////////////////////////////////////////////////////////
  // Stage utils
  ////////////////////////////////////////////////////////////////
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
    final s = _stageToString(stage);
    if (s.isEmpty) return '';
    return s[0].toUpperCase() + s.substring(1);
  }

  GameStage _stringToStage(String? s) {
    switch (s) {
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
        return GameStage.pregame;
    }
  }

  ////////////////////////////////////////////////////////////////
  // UI
  ////////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    final deck = ref.watch(cardsProvider);
    final hand = ref.watch(playerHandProvider);
    final table = ref.watch(tableCardProvider);
    final profile = ref.watch(providerUserProfile);
    // final activePlayers = _loadActivePlayers(profile);
    //show play button for dealer only
    final uid = ref.read(providerUserProfile).uid;
    final me = _playersWithRoles.firstWhere(
      (p) => p[FS_KEY_PLAYER_USER_ID] == uid,
      orElse: () => {},
    );
    final role = me[FS_KEY_ROLE] ?? 'Player';
    final showPlayButton = (role == 'Dealer') || (_gameOwnerId == profile.uid) || (role == 'Dealer / Small Blind');
    final isOwner = _activeGameId != null && _gameOwnerId == profile.uid;

    return WillPopScope(
      onWillPop: _confirmExit,
      child: Scaffold(
        floatingActionButton: showPlayButton
            ? FloatingActionButton(
                shape: ShapeBorder.lerp(
                  const CircleBorder(),
                  const StadiumBorder(),
                  0.5,
                ),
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
                    : const Icon(FontAwesomeIcons.play),
              )
            : null,
        appBar: AppBar(
          leading: IconButton(
            icon: const BackButtonIcon(),
            onPressed: () async {
              if (await _confirmExit()) {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(ActiveGamesScreen.routeName);
                }
              }
            },
          ),
          title: Text(_stageToDisplay(_gameStage)),
          actions: [
            if (isOwner)
              IconButton(
                onPressed: _editGame,
                icon: const Icon(Icons.settings),
              ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                // TODO: names/icons/profiles of all active players helper
                children: [],
              ),
              Text(
                'Deck has ${deck.length} cards remaining',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Builder(
                builder: (context) {
                  // final uid = ref.read(providerUserProfile).uid;
                  // if (_playersWithRoles.isEmpty) {
                  //   return const Text('No roles set');
                  // }

                  // final me = _playersWithRoles.firstWhere(
                  //   (p) => p[FS_KEY_PLAYER_USER_ID] == uid,
                  //   orElse: () => {},
                  // );

                  // if (me.isEmpty) {
                  //   return const Text('You are not part of this game.');
                  // }

                  final name = me[FS_KEY_PLAYER_DISPLAY_NAME] ?? 'You';
                  final role = me[FS_KEY_ROLE] ?? 'Player';

                  Color roleColor;
                  switch (role) {
                    case 'Dealer':
                      roleColor = Colors.amber;
                      break;
                    case 'Small Blind':
                      roleColor = Colors.blue;
                      break;
                    case 'Big Blind':
                      roleColor = Colors.red;
                      break;
                    default:
                      roleColor = Colors.grey;
                  }

                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Chip(
                      label: Text('$name ($role)'),
                      backgroundColor: roleColor.withOpacity(0.15),
                      side: BorderSide(color: roleColor),
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  );
                },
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
