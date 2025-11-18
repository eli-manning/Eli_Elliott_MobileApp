import 'package:csc322_starter_app/db_helpers/firestore_keys.dart';
import 'package:csc322_starter_app/main.dart';
import 'package:csc322_starter_app/providers/available_cards.dart';
import 'package:csc322_starter_app/providers/player_hand.dart';
import 'package:csc322_starter_app/providers/table_cards.dart';
import 'package:csc322_starter_app/screens/general/game/widgets/showdown_card.dart';
import 'package:csc322_starter_app/screens/general/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import 'controllers/game_controller.dart';
import 'models/game_stage.dart';
import 'widgets/cards_section.dart';
import 'widgets/players_header.dart';
import 'widgets/role_chip.dart';

class GameScreen extends ConsumerWidget {
  const GameScreen({super.key, this.initialGameId});

  final String? initialGameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider(initialGameId));
    final controller = ref.read(gameControllerProvider(initialGameId).notifier);
    final betController = TextEditingController();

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
            profile.uid;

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

    final myBet = (me[FS_KEY_BET_AMOUNT] as int?) ?? 0;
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
                    // const SizedBox(height: 8),
                    // Text(
                    //   'Deck has ${deck.length} cards remaining',
                    //   style: Theme.of(context).textTheme.titleMedium,
                    // ),
                    // const SizedBox(height: 8),
                    // Text(
                    //   'Current stage: $stageDisplay',
                    //   style: Theme.of(context).textTheme.bodyMedium,
                    // ),
                    // if (state.activeGameId != null) ...[
                    //   const SizedBox(height: 6),
                    //   _KeyValueText(label: 'Active game', value: state.activeGameId!),
                    //   _KeyValueText(
                    //     label: 'Next round #',
                    //     value: '${state.nextRoundNumber}',
                    //   ),
                    // ],
                    // if (state.lastSavedRoundId != null) ...[
                    //   const SizedBox(height: 6),
                    //   _KeyValueText(
                    //     label: 'Last saved round id',
                    //     value: state.lastSavedRoundId!,
                    //   ),
                    // ],
                    Text('Pot amount: ${controller.viewState.potAmount}'),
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

                    // if its my turn, show a button to advance the turn
                    // if (isMyTurn)
                    //   TextButton(
                    //     onPressed: () {
                    //       controller.nextTurn();
                    //     },
                    //     child: Text(
                    //       'Next persons turn',
                    //       textAlign: TextAlign.center,
                    //       style: TextStyle(
                    //         fontSize: 18,
                    //         fontWeight: FontWeight.bold,
                    //         color: Colors.green,
                    //       ),
                    //     ),
                    //   ),
                    if (isMyTurn) ...[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (canCheck)
                            TextButton(
                              onPressed: () async {
                                await controller.check(
                                  context,
                                  state.currentTurnIndex,
                                );
                              },
                              child: Text('Check'),
                            )
                          else
                            TextButton(
                              onPressed: () async {
                                await controller.placeBet(
                                  context,
                                  profile.uid,
                                  0,
                                  call: true,
                                );
                              },
                              child: Text('Call'),
                            ),
                          TextButton(
                            onPressed: () async {
                              await controller.fold(
                                context,
                                state.currentTurnIndex,
                              );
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
                                await controller.placeBet(
                                  context,
                                  profile.uid,
                                  amount,
                                );
                                betController.clear();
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
