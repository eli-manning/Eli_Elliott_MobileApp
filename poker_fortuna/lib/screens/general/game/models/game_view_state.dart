import 'package:csc322_starter_app/models/card.dart';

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
  }) {
    return GameViewState(
      hasDealt: hasDealt ?? this.hasDealt,
      revealedTableCards: revealedTableCards ?? this.revealedTableCards,
      activeGameId: activeGameId != null ? activeGameId() : this.activeGameId,
      gameOwnerId: gameOwnerId != null ? gameOwnerId() : this.gameOwnerId,
      currentRoundId:
          currentRoundId != null ? currentRoundId() : this.currentRoundId,
      stage: stage ?? this.stage,
      playersWithRoles: playersWithRoles ?? this.playersWithRoles,
      nextRoundNumber: nextRoundNumber ?? this.nextRoundNumber,
      isSavingRound: isSavingRound ?? this.isSavingRound,
      lastSavedRoundId:
          lastSavedRoundId != null ? lastSavedRoundId() : this.lastSavedRoundId,
      currentRoundPlayersMeta:
          currentRoundPlayersMeta ?? this.currentRoundPlayersMeta,
      currentRoundHands: currentRoundHands ?? this.currentRoundHands,
      currentTurnIndex: currentTurnIndex ?? this.currentTurnIndex,
    );
  }

  static GameViewState initial() => const GameViewState();
}
