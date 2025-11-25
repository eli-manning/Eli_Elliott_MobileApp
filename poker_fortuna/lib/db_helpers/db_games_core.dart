part of 'db_games.dart';

Future<bool> _gameNameExists(
  CollectionReference<Map<String, dynamic>> games,
  String name,
) async {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return false;
  final snapshot = await games
      .where(FS_KEY_GAME_NAME, isEqualTo: trimmed)
      .where(FS_KEY_STATUS, isEqualTo: 'active')
      .limit(1)
      .get();
  return snapshot.docs.isNotEmpty;
}

Future<String> _createGame({
  required CollectionReference<Map<String, dynamic>> games,
  required ProviderUserProfile profile,
  String? name,
  double? minBuyIn,
  int? maxPlayers,
  double? smallBlind,
  double? bigBlind,
  bool allowRebuys = true,
  String? notes,
}) async {
  final minBuyInInt = minBuyIn?.toInt() ?? 0;

  final payload = <String, dynamic>{
    FS_KEY_OWNER: profile.uid,
    FS_KEY_CREATED_BY: profile.uid,
    FS_KEY_CREATED_AT: FieldValue.serverTimestamp(),
    FS_KEY_STATUS: 'active',
    FS_KEY_PLAYER_COUNT: 1,
    FS_KEY_PLAYERS: {
      profile.uid: {
        FS_KEY_PLAYER_USER_ID: profile.uid,
        FS_KEY_PLAYER_DISPLAY_NAME: profile.wholeName,
        FS_KEY_PLAYER_ACTIVE: true,
        FS_KEY_CHIPS: minBuyInInt,
      },
    },
  };

  if (name != null && name.trim().isNotEmpty) {
    payload[FS_KEY_GAME_NAME] = name.trim();
  }
  if (minBuyIn != null) payload[FS_KEY_GAME_MIN_BUY_IN] = minBuyIn;
  if (maxPlayers != null) payload[FS_KEY_GAME_MAX_PLAYERS] = maxPlayers;
  if (smallBlind != null) {
    payload[FS_KEY_GAME_SMALL_BLIND_AMOUNT] = smallBlind;
  }
  if (bigBlind != null) payload[FS_KEY_GAME_BIG_BLIND_AMOUNT] = bigBlind;
  payload[FS_KEY_GAME_ALLOW_REBUYS] = allowRebuys;
  if (notes != null && notes.trim().isNotEmpty) {
    payload[FS_KEY_GAME_NOTES] = notes.trim();
  }

  final docRef = await games.add(payload);

  if (minBuyInInt > 0) {
    final updatedChips = await _deductChipsFromProfile(
      DbGames._db,
      profile.uid,
      minBuyInInt,
    );
    if (updatedChips != null) {
      profile.chips = updatedChips;
    }
  }

  return docRef.id;
}

Future<void> _updateGameSettings({
  required CollectionReference<Map<String, dynamic>> games,
  required String gameId,
  required String ownerUserId,
  required String name,
  required double minBuyIn,
  required int maxPlayers,
  required double smallBlind,
  required double bigBlind,
  required bool allowRebuys,
  String? notes,
}) async {
  final update = <String, dynamic>{
    FS_KEY_OWNER: ownerUserId,
    FS_KEY_CREATED_BY: ownerUserId,
    FS_KEY_GAME_NAME: name.trim(),
    FS_KEY_GAME_MIN_BUY_IN: minBuyIn,
    FS_KEY_GAME_MAX_PLAYERS: maxPlayers,
    FS_KEY_GAME_SMALL_BLIND_AMOUNT: smallBlind,
    FS_KEY_GAME_BIG_BLIND_AMOUNT: bigBlind,
    FS_KEY_GAME_ALLOW_REBUYS: allowRebuys,
  };

  if (notes != null && notes.trim().isNotEmpty) {
    update[FS_KEY_GAME_NOTES] = notes.trim();
  } else {
    update[FS_KEY_GAME_NOTES] = FieldValue.delete();
  }

  await games.doc(gameId).update(update);
}

