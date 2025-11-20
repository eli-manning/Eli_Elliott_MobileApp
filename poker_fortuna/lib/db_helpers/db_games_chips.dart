part of 'db_games.dart';

Future<int?> _deductChipsFromProfile(
  FirebaseFirestore db,
  String userId,
  int amount,
) async {
  if (amount <= 0) return null;
  final userRef = db.collection(FS_COL_IC_USER_PROFILES).doc(userId);

  try {
    return await db.runTransaction((tx) async {
      final snap = await tx.get(userRef);
      if (!snap.exists) return null;
      final data = snap.data() ?? {};
      final current = (data[FS_KEY_CHIPS] as num?)?.toInt() ?? 0;
      final updated = max(current - amount, 0);
      tx.update(userRef, {FS_KEY_CHIPS: updated});
      return updated;
    });
  } catch (_) {
    return null;
  }
}
