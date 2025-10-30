// -----------------------------------------------------------------------
// Filename: screen_home.dart
// Original Author: Dan Grissom
// Creation Date: 10/31/2024
// Copyright: (c) 2024 CSC322
// Description: This file contains the screen for a dummy home screen
//               history screen.

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////

// Flutter imports
import 'dart:async';
import 'dart:math';

// Flutter external package imports
import 'package:csc322_starter_app/models/card.dart';
import 'package:csc322_starter_app/providers/table_cards.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';

// App relative file imports
import '../../providers/available_cards.dart';
import '../../providers/player_hand.dart';
import '../../util/message_display/snackbar.dart';
import '../../widgets/cards/widget_poker_card.dart';

//////////////////////////////////////////////////////////////////////////
// StateFUL widget which manages state. Simply initializes the state object.
//////////////////////////////////////////////////////////////////////////
enum GameStage { preflop, theTurn, theRiver }

class GameScreen extends ConsumerStatefulWidget {
  static const routeName = '/game';

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

//////////////////////////////////////////////////////////////////////////
// The actual STATE which is managed by the above widget.
//////////////////////////////////////////////////////////////////////////
class _GameScreenState extends ConsumerState<GameScreen> {
  // The "instance variables" managed in this state
  bool _isInit = true;
  PokerCard? _lastDrawn;
  final _random = Random();

  ////////////////////////////////////////////////////////////////
  // Runs the following code once upon initialization
  ////////////////////////////////////////////////////////////////
  @override
  void didChangeDependencies() {
    // If first time running this code, update provider settings
    if (_isInit) {
      _init();
      _isInit = false;
      super.didChangeDependencies();
    }
  }

  @override
  void initState() {
    super.initState();
  }

  ////////////////////////////////////////////////////////////////
  // Initializes state variables and resources
  ////////////////////////////////////////////////////////////////
  Future<void> _init() async {}

  void _drawRandomCard(String recipient) {
    final deck = ref.read(cardsProvider);
    if (deck.isEmpty) {
      Snackbar.show(
        SnackbarDisplayType.SB_WARNING,
        'No more cards in the deck!',
        context,
      );
      return;
    }

    final index = _random.nextInt(deck.length);
    final drawnCard = deck[index];
    ref.read(cardsProvider.notifier).removeCard(drawnCard);

    if (recipient == 'table') {
      ref.read(tableCardProvider.notifier).addCard(drawnCard);
    } else if (recipient == 'player') {
      ref.read(playerHandProvider.notifier).addCard(drawnCard);
    }
    setState(() {
      _lastDrawn = drawnCard;
    });
  }
  void _nextStage() {
    final table = ref.read(tableCardProvider);
    switch (table.length) {
      case 0:
        // Deal the flop (3 cards)
        _dealCards('table', 3);
        break;
      case 3:
        // Deal the turn (1 card)
        _dealCards('table', 1);
        break;
      case 4:
        // Deal the river (1 card)
        _dealCards('table', 1);
        break;
      default:
        Snackbar.show(
          SnackbarDisplayType.SB_INFO,
          'All community cards have been dealt.',
          context,
        );
    }
  }

  void _resetGame() {
    ref.read(cardsProvider.notifier).resetDeck();
    ref.read(playerHandProvider.notifier).reset();
    ref.read(tableCardProvider.notifier).reset();

    setState(() {
      _lastDrawn = null;
    });
  }

  void _clear() {
    ref.read(playerHandProvider.notifier).reset();
    ref.read(tableCardProvider.notifier).reset();
  }

  void _dealCards(String recipient, int count) {
    for (int i = 0; i < count; i++) {
      _drawRandomCard(recipient);
    }
  }

  void _playGame() {
    if (ref.read(cardsProvider).length < 7) {
      _resetGame();
    }
    _clear();
    _dealCards('player', 2); // Deal 2 cards to player
    // _dealCards('table', 5); // Deal 5 cards to table
  }

  //////////////////////////////////////////////////////////////////////////
  // Primary Flutter method overridden which describes the layout and bindings for this widget.
  //////////////////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    final deck = ref.watch(cardsProvider);
    final hand = ref.watch(playerHandProvider);
    final table = ref.watch(tableCardProvider);
    GameStage gamestate = GameStage.preflop;

    // Return the scaffold
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        shape: ShapeBorder.lerp(CircleBorder(), StadiumBorder(), 0.5),
        onPressed: _playGame,
        splashColor: Theme.of(context).primaryColor,
        child: Icon(FontAwesomeIcons.play),
      ),
      appBar: AppBar(
        title: Text('Poker Fortuna - Game'),
        actions: [
          IconButton(
            onPressed: _nextStage,
            icon: Icon(FontAwesomeIcons.arrowRight),
          ),
          IconButton(
            onPressed: _resetGame,
            icon: Icon(FontAwesomeIcons.rotate),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Deck has ${deck.length} cards remaining',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(
              'Table cards (${table.length}):',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: WidgetPokerCard.emphasizedHeight + 16,
              child: table.isEmpty
                  ? Center(
                      child: Text(
                        'No cards on the table yet.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    )
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: table.length,
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      separatorBuilder: (_, __) => const SizedBox(width: 2),
                      itemBuilder: (context, index) {
                        final card = table[index];
                        return Center(
                          child: WidgetPokerCard(
                            card: card,
                            width: WidgetPokerCard.emphasizedWidth,
                            height: WidgetPokerCard.emphasizedHeight,
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),
            Text(
              'Current hand (${hand.length}):',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: WidgetPokerCard.emphasizedHeight + 16,
              child: hand.isEmpty
                  ? Center(
                      child: Text(
                        'No cards drawn yet.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    )
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: hand.length,
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      separatorBuilder: (_, __) => const SizedBox(width: 2),
                      itemBuilder: (context, index) {
                        final card = hand[index];
                        return Center(
                          child: WidgetPokerCard(
                            card: card,
                            width: WidgetPokerCard.emphasizedWidth,
                            height: WidgetPokerCard.emphasizedHeight,
                          ),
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
