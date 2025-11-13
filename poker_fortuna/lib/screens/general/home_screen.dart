// -----------------------------------------------------------------------
// Filename: screen_home.dart
// Description: Home screen that shows the player info and a list of games.
// -----------------------------------------------------------------------

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csc322_starter_app/db_helpers/db_games.dart';
import 'package:csc322_starter_app/db_helpers/firestore_keys.dart';
import 'package:csc322_starter_app/main.dart';
import 'package:csc322_starter_app/providers/game_players.dart';
import 'package:csc322_starter_app/providers/player_hand.dart';
import 'package:csc322_starter_app/providers/provider_user_profile.dart';
import 'package:csc322_starter_app/screens/general/add_game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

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
    final gameId = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (context) => const AddGame()));

    if (gameId == null) return;

    // Clear any existing hand and players, then add current user and go to game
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
    // Clear any existing hand, add player to Firestore game, then local provider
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
              _ProfileCard(profile: profile),
              const SizedBox(height: 16),
              // --- Quick actions: same height for both cards ---
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 160, // fixed height so both cards match
                      child: _QuickActionCard(
                        title: 'Join a Game',
                        subtitle: 'Browse active lobbies below',
                        icon: Icons.group,
                        color: theme.colorScheme.secondaryContainer,
                        foregroundColor: theme.colorScheme.onSecondaryContainer,
                        onTap: () {
                          final sectionContext =
                              activeSectionKey.currentContext;
                          if (sectionContext == null) return;
                          Scrollable.ensureVisible(
                            sectionContext,
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeInOut,
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 160, // same height as left card
                      child: _QuickActionCard(
                        title: 'Create Lobby',
                        subtitle: 'Start your own poker table',
                        icon: Icons.add_circle_outline,
                        color: theme.colorScheme.primaryContainer,
                        foregroundColor: theme.colorScheme.onPrimaryContainer,
                        onTap: () => _handleCreateGame(context, ref),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Active Games',
                key: activeSectionKey,
                style: theme.textTheme.titleMedium?.copyWith(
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

                  // ---------- FILTER: only show active games ----------
                  final allDocs = snapshot.data?.docs ?? [];
                  final activeDocs = allDocs.where((doc) {
                    final data = doc.data();
                    final statusRaw =
                        (data[FS_KEY_STATUS] as String?) ?? 'active';
                    return statusRaw.toLowerCase() == 'active';
                  }).toList();

                  if (activeDocs.isEmpty) {
                    return const _StatusMessage(
                      icon: Icons.hourglass_empty,
                      message:
                          'No active games right now. Create one to get started!',
                    );
                  }

                  return Column(
                    children: [
                      for (final doc in activeDocs)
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
  const _ProfileCard({required this.profile});

  final ProviderUserProfile profile;

  String get _initials {
    final first = profile.firstName.isNotEmpty ? profile.firstName[0] : '';
    final last = profile.lastName.isNotEmpty ? profile.lastName[0] : '';
    final combined = '$first$last'.trim();
    return combined.isEmpty ? 'P' : combined.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final avatar = profile.userImage;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            colorScheme.primaryContainer,
            colorScheme.primaryContainer.withOpacity(0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundImage: avatar,
            backgroundColor: colorScheme.primary.withOpacity(0.12),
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
                    const Icon(FontAwesomeIcons.coins, size: 18, color: Colors.black,),
                    const SizedBox(width: 8),
                    Text(
                      '${profile.chips} chips',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer.withOpacity(0.9),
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
    final textTheme = Theme.of(context).textTheme;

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: foregroundColor, size: 28),
              const SizedBox(height: 8),
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: foregroundColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: foregroundColor.withOpacity(0.85),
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

    final rawTitle = (data[FS_KEY_GAME_NAME] as String?)?.trim();
    final title = (rawTitle == null || rawTitle.isEmpty)
        ? 'Game $docId'
        : rawTitle;

    final statusString = (data[FS_KEY_STATUS] as String? ?? 'active').trim();
    final lowerStatus = statusString.toLowerCase();
    final status = lowerStatus.isEmpty
        ? 'Active'
        : '${lowerStatus[0].toUpperCase()}${lowerStatus.substring(1)}';

    final minBuyInValue = data[FS_KEY_GAME_MIN_BUY_IN];
    final maxPlayersValue = data[FS_KEY_GAME_MAX_PLAYERS];
    final currentPlayersValue = data[FS_KEY_PLAYER_COUNT];

    int? maxPlayers = maxPlayersValue is num ? maxPlayersValue.toInt() : null;
    int? currentPlayers = currentPlayersValue is num
        ? currentPlayersValue.toInt()
        : null;

    final details = <String>[];
    if (minBuyInValue is num) {
      details.add('Min buy-in: ${_formatCurrency(minBuyInValue)}');
    }
    if (maxPlayers != null) {
      final label = currentPlayers != null
          ? '$currentPlayers/$maxPlayers players'
          : 'Max $maxPlayers players';
      details.add(label);
    }

    final isActive = lowerStatus == 'active';
    final chipColor = isActive
        ? theme.colorScheme.secondaryContainer
        : theme.colorScheme.surfaceVariant.withOpacity(0.6);
    final chipTextColor = isActive
        ? theme.colorScheme.onSecondaryContainer
        : theme.colorScheme.onSurfaceVariant;

    return Card(
      color: theme.colorScheme.surfaceContainerHighest,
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
                // Title + details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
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
                // Status chip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: chipColor,
                    borderRadius: BorderRadius.circular(999),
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
                style: FilledButton.styleFrom(shape: const StadiumBorder()),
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
  const _StatusMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: theme.colorScheme.surfaceVariant.withOpacity(0.4),
      ),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
