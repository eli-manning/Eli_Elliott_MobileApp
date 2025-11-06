// -----------------------------------------------------------------------
// Filename: screen_home.dart
// Description: Minimal home screen that lists games and lets the user
//              jump into one.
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
import 'package:csc322_starter_app/screens/general/add_game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// App relative imports
import '../../db_helpers/firestore_keys.dart';

//////////////////////////////////////////////////////////////////////////
// Home Screen
//////////////////////////////////////////////////////////////////////////
class ActiveGamesScreen extends ConsumerWidget {
  static const routeName = '/active_games';

  const ActiveGamesScreen({super.key});

  Stream<QuerySnapshot<Map<String, dynamic>>> _gamesStream() {
    return FirebaseFirestore.instance
        .collection(FS_COL_GAMES)
        .orderBy(FS_KEY_CREATED_AT, descending: true)
        .snapshots();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final gameId = await Navigator.of(context).push<String>(
            MaterialPageRoute(builder: (context) => const AddGame()),
          );
          if (gameId == null) return;

          ref.read(playerHandProvider.notifier).reset();
          final userProfile = ref.read(providerUserProfile);
          ref.read(gamePlayersProvider.notifier).addPlayer(userProfile);

          context.pushNamed('game', pathParameters: {'id': gameId});
        },
        child: const Icon(Icons.add),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('All games', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _gamesStream(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('Unable to load games.'));
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(child: Text('No games yet.'));
                  }

                  return ListView.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data();
                      final title = (data[FS_KEY_GAME_NAME] as String?)?.trim();
                      final status =
                          (data[FS_KEY_STATUS] as String?) ?? 'active';
                      final minBuyInValue = data[FS_KEY_GAME_MIN_BUY_IN];
                      final maxPlayersValue = data[FS_KEY_GAME_MAX_PLAYERS];

                      final details = <String>['Status: $status'];
                      if (minBuyInValue is num) {
                        details.add(
                          'Min buy-in: \$${minBuyInValue.toStringAsFixed(2)}',
                        );
                      }
                      if (maxPlayersValue is num) {
                        final seats = maxPlayersValue is int
                            ? maxPlayersValue
                            : maxPlayersValue.toInt();
                        details.add('Seats: $seats');
                      }

                      final subtitle = details.isEmpty
                          ? null
                          : details.join(' • ');

                      return Card(
                        child: ListTile(
                          title: Text(
                            (title != null && title.isNotEmpty)
                                ? title
                                : 'Game ${doc.id}',
                          ),
                          subtitle: subtitle == null ? null : Text(subtitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            ref.read(playerHandProvider.notifier).reset();
                            final userProfile = ref.read(providerUserProfile);
                            await DbGames.addPlayerToGame(
                              gameId: doc.id,
                              player: userProfile,
                            );

                            ref
                                .read(gamePlayersProvider.notifier)
                                .addPlayer(userProfile);

                            context.pushNamed(
                              'game',
                              pathParameters: {'id': doc.id},
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
