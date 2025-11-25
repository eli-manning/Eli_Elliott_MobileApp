import 'package:flutter/material.dart';
import 'package:csc322_starter_app/db_helpers/db_games.dart';

class Avatar extends StatelessWidget {
  const Avatar({required this.userId, super.key});
  final String userId;

  @override
  Widget build(BuildContext context) {
    final avatarSeed = DbGames.getAvatarSeed(userId);
      
      return ClipOval(
        child: Image.network(
          "https://api.dicebear.com/7.x/adventurer/png?seed=$avatarSeed",
          width: 45,
          height: 45,
          fit: BoxFit.cover,
        ),
    );
  }
}