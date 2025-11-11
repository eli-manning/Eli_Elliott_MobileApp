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
}) async {
  final rounds = games.doc(gameId).collection(FS_SUBCOL_ROUNDS);
  final docRef = await rounds.add({
    FS_KEY_ROUND_NUMBER: roundNumber,
    FS_KEY_ROUND_STAGE: stage,
    FS_KEY_PLAYERS: players,
    FS_KEY_TABLE_CARDS: tableCards,
    FS_KEY_CREATED_AT: FieldValue.serverTimestamp(),
    FS_KEY_DEALER_INDEX: dealerIndex,
    FS_KEY_SMALL_BLIND_INDEX: smallBlindIndex,
    FS_KEY_BIG_BLIND_INDEX: bigBlindIndex,
    FS_KEY_TURN_INDEX: smallBlindIndex,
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
  int? turnIndex,
}) async {
  final roundRef = games
      .doc(gameId)
      .collection(FS_SUBCOL_ROUNDS)
      .doc(roundId);

  final payload = <String, dynamic>{
    FS_KEY_ROUND_STAGE: stage,
    FS_KEY_PLAYERS: players,
    FS_KEY_TABLE_CARDS: tableCards,
  };
  if (turnIndex != null) {
    payload[FS_KEY_TURN_INDEX] = turnIndex;
  }

  await roundRef.update(payload);
}

Future<void> _nextPlayerTurn({
  required CollectionReference<Map<String, dynamic>> games,
  required String gameId,
  required String roundId,
  required int nextTurnIndex,
}) async {
  final roundRef = games
      .doc(gameId)
      .collection(FS_SUBCOL_ROUNDS)
      .doc(roundId);
  await roundRef.update({
    FS_KEY_TURN_INDEX: nextTurnIndex,
  });
}
