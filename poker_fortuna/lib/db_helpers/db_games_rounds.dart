part of 'db_games.dart';

Future<String> _addRound({
  required CollectionReference<Map<String, dynamic>> games,
  required String gameId,
  required int roundNumber,
  required String stage,
  required List<Map<String, dynamic>> players,
  required List<Map<String, dynamic>> tableCards,
  required int dealerIndex,
  required int smallBlindIndex,
  required int bigBlindIndex,
  required int potAmount,
}) async {
  final rounds = games.doc(gameId).collection(FS_SUBCOL_ROUNDS);
  final docRef = await rounds.add({
    FS_KEY_ROUND_NUMBER: roundNumber,
    FS_KEY_ROUND_STAGE: stage,
    FS_KEY_GAME_POT_AMOUNT: potAmount,
    FS_KEY_PLAYERS: players,
    FS_KEY_TABLE_CARDS: tableCards,
    FS_KEY_CREATED_AT: FieldValue.serverTimestamp(),
    FS_KEY_DEALER_INDEX: dealerIndex,
    FS_KEY_SMALL_BLIND_INDEX: smallBlindIndex,
    FS_KEY_BIG_BLIND_INDEX: bigBlindIndex,
    FS_KEY_TURN_INDEX: smallBlindIndex,
    FS_KEY_TURNS_LEFT: players.length,
    FS_KEY_HIGHEST_BET_AMOUNT: 0,
  });
  return docRef.id;
}

Future<void> _updateRound({
  required CollectionReference<Map<String, dynamic>> games,
  required String gameId,
  required String roundId,
  required String stage,
  required List<Map<String, dynamic>> players,
  required List<Map<String, dynamic>> tableCards,
  List<Map<String, dynamic>>? showdownResults,
  int? dealerIndex,
  int? smallBlindIndex,
  int? bigBlindIndex,
  int? turnIndex,
  int? turnsLeft,
  int? highestBet,
  int? potAmount,
}) async {
  final roundRef = games.doc(gameId).collection(FS_SUBCOL_ROUNDS).doc(roundId);

  final payload = <String, dynamic>{
    FS_KEY_ROUND_STAGE: stage,
    FS_KEY_PLAYERS: players,
    FS_KEY_TABLE_CARDS: tableCards,
  };
  if (showdownResults != null) {
    payload[FS_KEY_SHOWDOWN_RESULTS] = showdownResults;
  }
  if (dealerIndex != null) {
    payload[FS_KEY_DEALER_INDEX] = dealerIndex;
  }
  if (smallBlindIndex != null) {
    payload[FS_KEY_SMALL_BLIND_INDEX] = smallBlindIndex;
  }
  if (bigBlindIndex != null) {
    payload[FS_KEY_BIG_BLIND_INDEX] = bigBlindIndex;
  }
  if (turnIndex != null) {
    payload[FS_KEY_TURN_INDEX] = turnIndex;
  }
  if (turnsLeft != null) {
    payload[FS_KEY_TURNS_LEFT] = turnsLeft;
  }
  if (turnsLeft != null) {
    payload[FS_KEY_HIGHEST_BET_AMOUNT] = highestBet;
  }
  if (potAmount != null) {
    payload[FS_KEY_GAME_POT_AMOUNT] = potAmount;
  }
  await roundRef.update(payload);
}

Future<void> _nextPlayerTurn({
  required CollectionReference<Map<String, dynamic>> games,
  required String gameId,
  required String roundId,
  required int nextTurnIndex,
  int? turnsLeft,
}) async {
  final roundRef = games.doc(gameId).collection(FS_SUBCOL_ROUNDS).doc(roundId);
  final payload = <String, dynamic>{FS_KEY_TURN_INDEX: nextTurnIndex};
  if (turnsLeft != null) {
    payload[FS_KEY_TURNS_LEFT] = turnsLeft;
  }
  await roundRef.update(payload);
}

Future<void> _addToPot({
  required CollectionReference<Map<String, dynamic>> games,
  required String gameId,
  required String roundId,
  required int amount,
}) async {
  final roundRef = await games
      .doc(gameId)
      .collection(FS_SUBCOL_ROUNDS)
      .doc(roundId)
      .get();
  final data = roundRef.data();

  if (data == null) return;
  final currentPot = data[FS_KEY_GAME_POT_AMOUNT];
  final payload = <String, dynamic>{
    FS_KEY_GAME_POT_AMOUNT: currentPot + amount,
  };
  await games
      .doc(gameId)
      .collection(FS_SUBCOL_ROUNDS)
      .doc(roundId)
      .update(payload);
}
