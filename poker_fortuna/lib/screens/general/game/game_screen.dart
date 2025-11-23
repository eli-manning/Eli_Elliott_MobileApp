import 'package:csc322_starter_app/db_helpers/firestore_keys.dart';
import 'package:csc322_starter_app/main.dart';
import 'package:csc322_starter_app/providers/available_cards.dart';
import 'package:csc322_starter_app/providers/chat_controller.dart';
import 'package:csc322_starter_app/providers/player_hand.dart';
import 'package:csc322_starter_app/providers/table_cards.dart';
import 'package:csc322_starter_app/screens/general/game/widgets/showdown_card.dart';
import 'package:csc322_starter_app/screens/general/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:pubnub/pubnub.dart';

import 'controllers/game_controller.dart';
import 'models/game_stage.dart';
import 'widgets/cards_section.dart';
import 'widgets/players_header.dart';
import 'widgets/role_chip.dart';

final chatInputControllerProvider = Provider.autoDispose<TextEditingController>(
  (ref) {
    final c = TextEditingController();
    ref.onDispose(() => c.dispose());
    return c;
  },
);

final chatScrollControllerProvider = Provider.autoDispose<ScrollController>((
  ref,
) {
  final c = ScrollController();
  ref.onDispose(() => c.dispose());
  return c;
});

final actionInProgressProvider = StateProvider.autoDispose<bool>(
  (ref) => false,
);

class GameScreen extends ConsumerWidget {
  const GameScreen({super.key, this.initialGameId});

  final String? initialGameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider(initialGameId));
    final controller = ref.read(gameControllerProvider(initialGameId).notifier);
    final betController = TextEditingController();
    final actionInProgress = ref.watch(actionInProgressProvider);
    late final String chatChannel;
    final chatController = ref.read(chatControllerProvider.notifier);
    final chatStream = ref.watch(chatControllerProvider);

    ref.listen(chatControllerProvider, (_, __) {});

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (initialGameId != null) {
        ref.read(chatControllerProvider.notifier).joinGameChat(initialGameId!);
      }
    });

    final chatInputController = ref.watch(chatInputControllerProvider);
    final scrollController = ref.watch(chatScrollControllerProvider);

    ref.watch(cardsProvider);
    final hand = ref.watch(playerHandProvider);
    final table = ref.watch(tableCardProvider);
    final profile = ref.watch(providerUserProfile);
    final isMyTurn =
        state.currentRoundPlayersMeta.isNotEmpty &&
        state.currentTurnIndex >= 0 &&
        state.currentTurnIndex < state.currentRoundPlayersMeta.length &&
        state.currentRoundPlayersMeta[state
                .currentTurnIndex][FS_KEY_PLAYER_USER_ID] ==
            profile.uid &&
        !(state.currentRoundPlayersMeta[state
                    .currentTurnIndex][FS_KEY_HAS_FOLDED]
                as bool? ??
            false) &&
        !actionInProgress;

    final uid = profile.uid;
    final me = state.playersWithRoles.firstWhere(
      (p) => p[FS_KEY_PLAYER_USER_ID] == uid,
      orElse: () => {},
    );
    final role = me[FS_KEY_ROLE] ?? 'Player';
    final showPlayButton =
        (role == 'Dealer' ||
            role == 'Dealer / Small Blind' ||
            state.gameOwnerId == profile.uid) &&
        state.stage == GameStage.pregame;
    final stageDisplay = gameStageToDisplay(state.stage);

    final myBet = state.playerBets[uid] ?? (me[FS_KEY_BET_AMOUNT] as int?) ?? 0;
    final highestBet = state.currentBetAmount;
    final canCheck = myBet == highestBet;
    final isShowdown = state.stage == GameStage.showdown;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldLeave = await controller.confirmExit(context);
        if (shouldLeave) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        floatingActionButton: showPlayButton
            ? FloatingActionButton(
                shape: ShapeBorder.lerp(
                  const CircleBorder(),
                  const StadiumBorder(),
                  0.5,
                ),
                onPressed: state.isSavingRound
                    ? null
                    : () => controller.handlePlayPressed(context),
                splashColor: Theme.of(context).primaryColor,
                child: state.isSavingRound
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(FontAwesomeIcons.play),
              )
            : null,
        appBar: AppBar(
          leading: IconButton(
            icon: const BackButtonIcon(),
            onPressed: () async {
              final ok = await controller.confirmExit(context);
              if (!ok) return;
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(HomeScreen.routeName);
              }
            },
          ),
          title: Text(stageDisplay),
          actions: [
            if (state.gameOwnerId == profile.uid)
              IconButton(
                onPressed: () => controller.editGame(context),
                icon: const Icon(Icons.settings),
              ),
          ],
        ),
        body: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PlayersHeader(
                      players: state.playersWithRoles.isNotEmpty
                          ? state.playersWithRoles
                          : state.currentRoundPlayersMeta,
                      currentTurnIndex: state.currentTurnIndex,
                    ),
                    Text('Pot amount: ${state.potAmount}'),
                    CardsSection(
                      title: 'Table cards (${table.length}):',
                      cards: table,
                      faceDownLimit: state.revealedTableCards,
                    ),
                    Center(
                      child: CardsSection(
                        title: 'Current hand (${hand.length}):',
                        cards: hand,
                        playerHand: true,
                      ),
                    ),
                    if (isMyTurn) ...[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (canCheck)
                            TextButton(
                              onPressed: () async {
                                final notifier = ref.read(
                                  actionInProgressProvider.notifier,
                                );
                                if (notifier.state) return;
                                notifier.state = true;
                                try {
                                  await controller.check(
                                    context,
                                    state.currentTurnIndex,
                                  );
                                } finally {
                                  notifier.state = false;
                                }
                                ;
                              },
                              child: Text('Check'),
                            )
                          else
                            TextButton(
                              onPressed: () async {
                                final notifier = ref.read(
                                  actionInProgressProvider.notifier,
                                );
                                if (notifier.state) return;
                                notifier.state = true;
                                try {
                                  await controller.call(context, profile.uid);
                                } finally {
                                  notifier.state = false;
                                }
                                ;
                              },
                              child: Text('Call'),
                            ),
                          TextButton(
                            onPressed: () async {
                              final notifier = ref.read(
                                actionInProgressProvider.notifier,
                              );
                              if (notifier.state) return;
                              notifier.state = true;
                              try {
                                await controller.fold(
                                  context,
                                  state.currentTurnIndex,
                                );
                              } finally {
                                notifier.state = false;
                              }
                              ;
                            },
                            child: Text('Fold'),
                          ),
                          SizedBox(
                            width: 80,
                            child: TextField(
                              controller: betController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Raise',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () async {
                              final amount =
                                  int.tryParse(betController.text) ?? 0;
                              if (amount > 0) {
                                final notifier = ref.read(
                                  actionInProgressProvider.notifier,
                                );
                                if (notifier.state) return;
                                notifier.state = true;
                                try {
                                  await controller.placeBet(
                                    context,
                                    profile.uid,
                                    amount,
                                  );
                                  betController.clear();
                                } finally {
                                  notifier.state = false;
                                }
                                ;
                              }
                            },
                            child: const Text('Raise'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (isShowdown && state.showdownResults.isNotEmpty) ...[
              Positioned.fill(
                child: ModalBarrier(
                  color: Colors.black.withValues(alpha: 0.64),
                  dismissible: false,
                ),
              ),
              Align(
                alignment: Alignment.center,
                child: ShowdownCard(
                  results: state.showdownResults,
                  potAmount: state.potAmount,
                  tableCards: table,
                  playerHands: state.currentRoundHands,
                ),
              ),
            ],

            Positioned(
              bottom: 60,
              left: 0,
              right: 0,
              child: Container(
                height: 250,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: StreamBuilder(
                        stream: chatStream,
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return SizedBox();

                          final controller = ref.read(
                            chatControllerProvider.notifier,
                          );
                          final messages = controller.messageBuffer;

                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (scrollController.hasClients) {
                              scrollController.jumpTo(
                                scrollController.position.maxScrollExtent,
                              );
                            }
                          });

                          return ListView.builder(
                            controller: scrollController,
                            padding: const EdgeInsets.all(8),
                            itemCount: messages.length,
                            itemBuilder: (context, i) {
                              final env = messages[i];
                              return ListTile(
                                title: Text(
                                  env.payload['text'] ?? '',
                                  style: const TextStyle(color: Colors.white),
                                ),
                                subtitle: Text(
                                  env.payload['sender'] ?? '',
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: chatInputController,
                            decoration: InputDecoration(
                              fillColor: Colors.white,
                              filled: true,
                              hintText: "Message...",
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.send),
                          color: Colors.white,
                          onPressed: () {
                            final text = chatInputController.text.trim();
                            if (text.isNotEmpty) {
                              chatController.sendMessage(text);
                              chatInputController.clear();
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: RoleChip(
          playerData: me.isEmpty ? null : me,
          isMyTurn: isMyTurn,
        ),
      ),
    );
  }
}
