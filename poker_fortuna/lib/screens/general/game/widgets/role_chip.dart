import 'package:csc322_starter_app/db_helpers/firestore_keys.dart';
import 'package:flutter/material.dart';

class RoleChip extends StatelessWidget {
  const RoleChip({required this.playerData, super.key, required this.isMyTurn});

  final Map<String, dynamic>? playerData;
  final bool isMyTurn;

  @override
  Widget build(BuildContext context) {
    if (playerData == null || playerData!.isEmpty) {
      return const SizedBox.shrink();
    }

    final name = playerData![FS_KEY_PLAYER_DISPLAY_NAME] ?? 'You';
    final role = playerData![FS_KEY_ROLE] ?? 'Player';

    final color = _roleColor(role);

    return Chip(
      label: Text('$name ($role)'),
      backgroundColor: color.withValues(alpha: 0.15),
      side: BorderSide(color: isMyTurn ? Colors.green : color),
      labelStyle: TextStyle(fontWeight: FontWeight.bold, color: isMyTurn ? Colors.green : null,
      ),
    );
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'Dealer':
      case 'Dealer / Small Blind':
        return Colors.amber;
      case 'Small Blind':
        return Colors.blue;
      case 'Big Blind':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

}
