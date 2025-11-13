// -----------------------------------------------------------------------
// Filename: screen_home.dart
// Description: Home screen that highlights the player's info and the
//              currently available poker games.
// -----------------------------------------------------------------------

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////

// Flutter external package imports
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csc322_starter_app/db_helpers/db_games.dart';
import 'package:csc322_starter_app/main.dart';
import 'package:csc322_starter_app/providers/game_players.dart';
import 'package:csc322_starter_app/providers/player_hand.dart';
import 'package:csc322_starter_app/providers/provider_user_profile.dart';
import 'package:csc322_starter_app/screens/general/add_game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

// App relative imports
import '../../db_helpers/firestore_keys.dart';

//////////////////////////////////////////////////////////////////////////
// Home Screen
//////////////////////////////////////////////////////////////////////////
class HomeScreen extends ConsumerWidget {
  static const routeName = '/home';

  const HomeScreen({super.key});

  Stream<QuerySnapshot<Map<String, dynamic>>> _gamesStream() {
    return FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .orderBy(FS_KEY_CREATED_AT, descending: true)
        .snapshots();
  }

  Future<void> _handleCreateGame(BuildContext context, WidgetRef ref) async {
    final gameId = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (context) => const AddGame()),
    );
    if (gameId == null) return;

    ref.read(playerHandProvider.notifier).reset();
    final userProfile = ref.read(providerUserProfile);
    ref.read(gamePlayersProvider.notifier).addPlayer(userProfile);

    context.pushNamed('game', pathParameters: {'id': gameId});
  }

  Future<void> _handleJoinGame({
    required BuildContext context,
    required WidgetRef ref,
    required String gameId,
  }) async {
    ref.read(playerHandProvider.notifier).reset();
    final userProfile = ref.read(providerUserProfile);
    await DbGames.addPlayerToGame(gameId: gameId, player: userProfile);
    ref.read(gamePlayersProvider.notifier).addPlayer(userProfile);

    context.pushNamed('game', pathParameters: {'id': gameId});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(providerUserProfile);
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;
    final activeSectionKey = GlobalKey();

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 29, 16, 0),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _handleCreateGame(context, ref),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ProfileCard(
                profile: profile,
                colorScheme: colorScheme,
                textTheme: textTheme,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionCard(
                      title: 'Join a Game',
                      subtitle: 'Browse active lobbies below',
                      icon: Icons.group,
                      color: colorScheme.secondaryContainer,
                      foregroundColor: colorScheme.onSecondaryContainer,
                      onTap: () {
                        final sectionContext = activeSectionKey.currentContext;
                        if (sectionContext == null) return;
                        Scrollable.ensureVisible(
                          sectionContext,
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeInOut,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickActionCard(
                      title: 'Create Lobby',
                      subtitle: 'Start your own poker table',
                      icon: Icons.add_circle_outline,
                      color: colorScheme.primaryContainer,
                      foregroundColor: colorScheme.onPrimaryContainer,
                      onTap: () => _handleCreateGame(context, ref),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Active Games',
                key: activeSectionKey,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _gamesStream(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const _StatusMessage(
                      icon: Icons.error_outline,
                      message: 'Unable to load games right now.',
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const _StatusMessage(
                      icon: Icons.hourglass_empty,
                      message: 'No games yet. Be the first to create one!',
                    );
                  }

                  return Column(
                    children: [
                      for (final doc in docs)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _GameCard(
                            docId: doc.id,
                            data: doc.data(),
                            onJoin: () => _handleJoinGame(
                              context: context,
                              ref: ref,
                              gameId: doc.id,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.colorScheme,
    required this.textTheme,
  });

  final ProviderUserProfile profile;
  final ColorScheme colorScheme;
  final TextTheme textTheme;

  String get _initials {
    final first = profile.firstName.isNotEmpty ? profile.firstName[0] : '';
    final last = profile.lastName.isNotEmpty ? profile.lastName[0] : '';
    final combined = '$first$last'.trim();
    return combined.isEmpty ? 'P' : combined.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final avatar = profile.userImage;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            colorScheme.primaryContainer,
            _withOpacity(colorScheme.primaryContainer, 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _withOpacity(colorScheme.primary, 0.15),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundImage: avatar,
            backgroundColor: _withOpacity(colorScheme.primary, 0.12),
            child: avatar == null
                ? Text(
                    _initials,
                    style: textTheme.headlineSmall?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.wholeName,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(FontAwesomeIcons.coins, color: Colors.black),
                    const SizedBox(width: 8,),
                    Text(
                      '${profile.chips} chips',
                      style: textTheme.bodyMedium?.copyWith(
                        color: _withOpacity(colorScheme.onPrimaryContainer, 0.85),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.foregroundColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color foregroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: foregroundColor, size: 28),
              const SizedBox(height: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: foregroundColor,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _withOpacity(foregroundColor, 0.85),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.docId,
    required this.data,
    required this.onJoin,
  });

  final String docId;
  final Map<String, dynamic> data;
  final VoidCallback onJoin;

  String _formatCurrency(num value) {
    if (value == value.roundToDouble()) {
      return '\$${value.toInt()}';
    }
    return '\$${value.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = (data[FS_KEY_GAME_NAME] as String?)?.trim();
    final statusRaw = (data[FS_KEY_STATUS] as String?) ?? 'active';
    final status =
        statusRaw.isEmpty ? 'Active' : '${statusRaw[0].toUpperCase()}${statusRaw.substring(1)}';
    final minBuyInValue = data[FS_KEY_GAME_MIN_BUY_IN];
    final maxPlayersValue = data[FS_KEY_GAME_MAX_PLAYERS];
    final currentPlayersValue = data[FS_KEY_PLAYER_COUNT];
    final playersList = data[FS_KEY_PLAYERS];

    int? maxPlayers;
    if (maxPlayersValue is num) {
      maxPlayers = maxPlayersValue.toInt();
    }

    int? currentPlayers;
    if (currentPlayersValue is num) {
      currentPlayers = currentPlayersValue.toInt();
    } else if (playersList is List) {
      currentPlayers = playersList.where((player) {
        if (player is Map && player.containsKey(FS_KEY_PLAYER_ACTIVE)) {
          final isActive = player[FS_KEY_PLAYER_ACTIVE];
          if (isActive is bool) return isActive;
        }
        return true;
      }).length;
    }

    final details = <String>[];
    if (minBuyInValue is num) {
      details.add('Min buy-in: ${_formatCurrency(minBuyInValue)}');
    }
    if (maxPlayers != null) {
      final playersLabel = currentPlayers != null
          ? '$currentPlayers/$maxPlayers players'
          : 'Max $maxPlayers players';
      details.add(playersLabel);
    }

    final isActive = statusRaw.toLowerCase() == 'active';
    final chipColor = isActive
        ? theme.colorScheme.secondaryContainer
        : _withOpacity(theme.colorScheme.surfaceContainerHighest, 0.6);
    final chipTextColor = isActive
        ? theme.colorScheme.onSecondaryContainer
        : theme.colorScheme.onSurfaceVariant;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (title != null && title.isNotEmpty)
                            ? title
                            : 'Game $docId',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          details.join(' • '),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: chipColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: chipTextColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onJoin,
                child: const Text('Join'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: _withOpacity(theme.colorScheme.surfaceContainerHighest, 0.4),
      ),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

Color _withOpacity(Color color, double opacity) {
  final normalized = opacity.clamp(0.0, 1.0);
  final alpha = (normalized * 255).round();
  final safeAlpha = alpha.clamp(0, 255).toInt();
  return color.withAlpha(safeAlpha);
}
