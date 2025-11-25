import 'package:flutter/material.dart';
import 'package:csc322_starter_app/db_helpers/db_games.dart';

class Avatar extends StatelessWidget {
  const Avatar({required this.userId, super.key});
  final String userId;

  @override
  Widget build(BuildContext context) {
    const size = 45.0;

    return FutureBuilder<String>(
      future: DbGames.getAvatarSeed(userId),
      builder: (context, snapshot) {
        final seed = snapshot.data;
        if (seed == null || seed.isEmpty) {
          return _placeholder(size);
        }
        return ClipOval(
          child: Image.network(
            "https://api.dicebear.com/7.x/adventurer/png?seed=$seed",
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _placeholder(size),
          ),
        );
      },
    );
  }

  Widget _placeholder(double size) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: Colors.grey.shade800,
      child: const Icon(Icons.person, color: Colors.white70),
    );
  }
}
