import 'package:csc322_starter_app/db_helpers/firestore_keys.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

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

    final iconColor = IconTheme.of(context).color;

    return Chip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$name ($role)',
            style: TextStyle(
              color: isMyTurn ? Colors.green : null,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '${playerData![FS_KEY_CHIPS] ?? 0}',
            style: TextStyle(color: iconColor, fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 2),
          const Icon(FontAwesomeIcons.coins, size: 18),
        ],
      ),
      backgroundColor: color.withValues(alpha: 0.15),
      side: BorderSide(color: isMyTurn ? Colors.green : color),
      labelStyle: const TextStyle(fontWeight: FontWeight.bold),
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
