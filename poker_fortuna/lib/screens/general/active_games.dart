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
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// App relative imports
import '../../db_helpers/firestore_keys.dart';
import 'game.dart';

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
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const GameScreen(initialGameId: 'new',),
            ),
          );
        },
        child: const Icon(Icons.add),
        tooltip: 'Start New Game',
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'All games',
              style: Theme.of(context).textTheme.titleMedium,
            ),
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
                      final status = (data[FS_KEY_STATUS] as String?) ?? 'active';
                      return Card(
                        child: ListTile(
                          title: Text('Game ${doc.id}'),
                          subtitle: Text('Status: $status'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => GameScreen(initialGameId: doc.id),
                              ),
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
