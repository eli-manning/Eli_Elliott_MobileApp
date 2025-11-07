enum GameStage { pregame, preflop, flop, turn, river }

String gameStageToKey(GameStage stage) {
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

GameStage gameStageFromKey(String? key) {
  switch (key) {
    case 'preflop':
      return GameStage.preflop;
    case 'flop':
      return GameStage.flop;
    case 'turn':
      return GameStage.turn;
    case 'river':
      return GameStage.river;
    case 'pregame':
    default:
      return GameStage.pregame;
  }
}

String gameStageToDisplay(GameStage stage) {
  final key = gameStageToKey(stage);
  if (key.isEmpty) return '';
  return key[0].toUpperCase() + key.substring(1);
}
