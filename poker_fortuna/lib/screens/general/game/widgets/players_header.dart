import 'package:csc322_starter_app/db_helpers/firestore_keys.dart';
import 'package:csc322_starter_app/screens/general/game/widgets/avatar.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class PlayersHeader extends StatelessWidget {
  const PlayersHeader({
    required this.players,
    super.key,
    required this.currentTurnIndex,
  });

  final List<Map<String, dynamic>> players;
  final int? currentTurnIndex;

  @override
  Widget build(BuildContext context) {
    final deduped = _dedupePlayers(players);

    if (deduped.isEmpty) {
      return const Row(
        children: [
          Icon(Icons.people_outline),
          SizedBox(width: 8),
          Expanded(child: Text('No active players yet.')),
        ],
      );
    }

    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (int i = 0; i < deduped.length; i++)
            _PlayerBadge(
              gameData: deduped[i],
              isCurrentTurn: i == (currentTurnIndex ?? -1),
            ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _dedupePlayers(List<Map<String, dynamic>> input) {
    final deduped = <Map<String, dynamic>>[];
    final seen = <String>{};
    for (final player in input) {
      final uid = (player[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
      if (uid.isEmpty || !seen.add(uid)) continue;
      deduped.add(Map<String, dynamic>.from(player));
    }
    return deduped;
  }
}

class _PlayerBadge extends StatelessWidget {
  const _PlayerBadge({required this.gameData, this.isCurrentTurn = false});

  final Map<String, dynamic> gameData;
  final bool isCurrentTurn;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final name = ((gameData[FS_KEY_PLAYER_DISPLAY_NAME] as String?) ?? '').trim();
    final firstName = name.split(' ').first;
    final uid = (gameData[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
    final role = (gameData[FS_KEY_ROLE] as String?) ?? '';
    String roleInitials = role;
    switch (role) {
      case 'Dealer / Small Blind':
        roleInitials = 'D/SB';
      case 'Dealer':
        roleInitials = 'D';
      case 'Small Blind':
        roleInitials = 'SB';
      case 'Big Blind':
        roleInitials = 'BB';
      default:
        break;
    }
    final dynamic value = gameData[FS_KEY_BET_AMOUNT] ?? gameData[FS_KEY_CHIPS];
    int? chips;
    if (value is num) {
      chips = value.toInt();
    } else if (value is String) {
      chips = int.tryParse(value);
    } else {
      chips = null;
    }
    //if player has folded, grey them out
    final folded = gameData[FS_KEY_HAS_FOLDED] == true;
    final displayName = name.isEmpty ? 'Player' : firstName;
    Color color;
    if (!folded) {
      color = _roleColor(role, scheme);
    } else {
      color = Colors.grey;
    }
    final initials = _initials(displayName, uid);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Avatar + role icon stacked
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: isCurrentTurn
                      ? Border.all(color: Colors.green, width: 3)
                      : null,
                ),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: color.withValues(alpha: 0.2),
                  child: Avatar(userId: uid),
                  // Text(
                  //   initials,
                  //   style: const TextStyle(
                  //     fontWeight: FontWeight.bold,
                  //     fontSize: 12,
                  //     color: Colors.white,
                  //   ),
                  // ),
                ),
              ),
              // Small role icon in top-right over the avatar
              if (role.isNotEmpty)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      shape: BoxShape.circle,
                    ),
                    child: FaIcon(_roleIcon(role), size: 11, color: color),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 2),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayName,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              // Text(
              //   role.isEmpty ? 'Active' : roleInitials,
              //   style: textTheme.bodySmall,
              // ),
              Row(
                children: [
                  Text(
                    '${chips ?? 0}',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    FontAwesomeIcons.coins,
                    size: 10,
                    color: Colors.white,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _roleColor(String role, ColorScheme scheme) {
    switch (role) {
      case 'Dealer':
      case 'Dealer / Small Blind':
        return Colors.amber.shade700;
      case 'Small Blind':
        return Colors.blue.shade600;
      case 'Big Blind':
        return Colors.red.shade600;
      default:
        return scheme.primary;
    }
  }

  IconData _roleIcon(String role) {
    switch (role) {
      case 'Dealer':
      case 'Dealer / Small Blind':
        return FontAwesomeIcons.award;
      case 'Small Blind':
        return FontAwesomeIcons.arrowDown;
      case 'Big Blind':
        return FontAwesomeIcons.arrowUp;
      default:
        return FontAwesomeIcons.user;
    }
  }

  String _initials(String name, String uid) {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) {
      final parts = trimmed.split(RegExp(r'\s+'));
      if (parts.length == 1) {
        final chunk = parts.first;
        final len = chunk.length > 2 ? 2 : chunk.length;
        return chunk.substring(0, len).toUpperCase();
      }
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    if (uid.isNotEmpty) {
      final len = uid.length > 2 ? 2 : uid.length;
      return uid.substring(0, len).toUpperCase();
    }
    return '--';
  }
}
