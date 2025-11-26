import 'package:csc322_starter_app/models/card.dart';
import 'package:poker_solver/hand.dart';

import 'game_stage.dart';

class GameViewState {
  const GameViewState({
    this.hasDealt = false,
    this.revealedTableCards = 0,
    this.activeGameId,
    this.gameOwnerId,
    this.currentRoundId,
    this.stage = GameStage.pregame,
    this.playersWithRoles = const [],
    this.nextRoundNumber = 1,
    this.isSavingRound = false,
    this.lastSavedRoundId,
    this.currentRoundPlayersMeta = const [],
    this.currentRoundHands = const {},
    this.currentTurnIndex = -1,
    this.playerBets = const {},
    this.currentBetAmount = 0,
    this.potAmount = 0,
    this.turnsRemaining = 0,
    this.smallBlindAmount = 0,
    this.bigBlindAmount = 0,
    this.showdownResults = const [],
    this.solvedHands = const [],
    this.allowRebuys = true,
  });

  final bool hasDealt;
  final int revealedTableCards;
  final String? activeGameId;
  final String? gameOwnerId;
  final String? currentRoundId;
  final GameStage stage;
  final List<Map<String, dynamic>> playersWithRoles;
  final int nextRoundNumber;
  final bool isSavingRound;
  final String? lastSavedRoundId;
  final List<Map<String, dynamic>> currentRoundPlayersMeta;
  final Map<String, List<PokerCard>> currentRoundHands;
  final int currentTurnIndex;
  final Map<String, int> playerBets;
  final int currentBetAmount;
  final int potAmount;
  final int turnsRemaining;
  final int smallBlindAmount;
  final int bigBlindAmount;
  final List<Map<String, dynamic>> showdownResults;
  final List<Hand> solvedHands;
  final bool allowRebuys;

  GameViewState copyWith({
    bool? hasDealt,
    int? revealedTableCards,
    String? Function()? activeGameId,
    String? Function()? gameOwnerId,
    String? Function()? currentRoundId,
    GameStage? stage,
    List<Map<String, dynamic>>? playersWithRoles,
    int? nextRoundNumber,
    bool? isSavingRound,
    String? Function()? lastSavedRoundId,
    List<Map<String, dynamic>>? currentRoundPlayersMeta,
    Map<String, List<PokerCard>>? currentRoundHands,
    int? currentTurnIndex,
    Map<String, int>? playerBets,
    int? currentBetAmount,
    int? potAmount,
    int? turnsRemaining,
    int? smallBlindAmount,
    int? bigBlindAmount,
    List<Map<String, dynamic>>? showdownResults,
    List<Hand>? solvedHands,
    bool? allowRebuys,
  }) {
    return GameViewState(
      hasDealt: hasDealt ?? this.hasDealt,
      revealedTableCards: revealedTableCards ?? this.revealedTableCards,
      activeGameId: activeGameId != null ? activeGameId() : this.activeGameId,
      gameOwnerId: gameOwnerId != null ? gameOwnerId() : this.gameOwnerId,
      currentRoundId: currentRoundId != null
          ? currentRoundId()
          : this.currentRoundId,
      stage: stage ?? this.stage,
      playersWithRoles: playersWithRoles ?? this.playersWithRoles,
      nextRoundNumber: nextRoundNumber ?? this.nextRoundNumber,
      isSavingRound: isSavingRound ?? this.isSavingRound,
      lastSavedRoundId: lastSavedRoundId != null
          ? lastSavedRoundId()
          : this.lastSavedRoundId,
      currentRoundPlayersMeta:
          currentRoundPlayersMeta ?? this.currentRoundPlayersMeta,
      currentRoundHands: currentRoundHands ?? this.currentRoundHands,
      currentTurnIndex: currentTurnIndex ?? this.currentTurnIndex,
      playerBets: playerBets ?? this.playerBets,
      currentBetAmount: currentBetAmount ?? this.currentBetAmount,
      potAmount: potAmount ?? this.potAmount,
      turnsRemaining: turnsRemaining ?? this.turnsRemaining,
      smallBlindAmount: smallBlindAmount ?? this.smallBlindAmount,
      bigBlindAmount: bigBlindAmount ?? this.bigBlindAmount,
      showdownResults: showdownResults ?? this.showdownResults,
      solvedHands: solvedHands ?? this.solvedHands,
      allowRebuys: allowRebuys ?? this.allowRebuys,
    );
  }

  static GameViewState initial() => const GameViewState();
}
