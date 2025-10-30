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
class ScreenHome extends ConsumerStatefulWidget {
  static const routeName = '/home';

  @override
  ConsumerState<ScreenHome> createState() => _ScreenHomeState();
}

//////////////////////////////////////////////////////////////////////////
// The actual STATE which is managed by the above widget.
//////////////////////////////////////////////////////////////////////////
class _ScreenHomeState extends ConsumerState<ScreenHome> {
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

  void _drawRandomCard() {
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
    ref.read(playerHandProvider.notifier).addCard(drawnCard);

    setState(() {
      _lastDrawn = drawnCard;
    });
  }

  //////////////////////////////////////////////////////////////////////////
  // Primary Flutter method overridden which describes the layout and bindings for this widget.
  //////////////////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    final deck = ref.watch(cardsProvider);
    final hand = ref.watch(playerHandProvider);

    // Return the scaffold
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        shape: ShapeBorder.lerp(CircleBorder(), StadiumBorder(), 0.5),
        onPressed: _drawRandomCard,
        splashColor: Theme.of(context).primaryColor,
        child: Icon(FontAwesomeIcons.shuffle),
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
            if (_lastDrawn != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Last drawn card',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 12),
                      WidgetPokerCard(card: _lastDrawn!, emphasize: true),
                    ],
                  ),
                ),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Tap the shuffle button to draw a card.',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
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
