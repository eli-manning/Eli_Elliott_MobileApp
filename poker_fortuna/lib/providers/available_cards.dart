import 'package:csc322_starter_app/models/card.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:csc322_starter_app/data/initial_cards.dart';

class AvailableCards extends StateNotifier<List<PokerCard>> {
  AvailableCards() : super(startingCards);

  void removeCard(PokerCard card) {
    state = state.where((c) => c != card).toList();
  }

  void resetDeck() {
    state = List<PokerCard>.from(startingCards);
  }

  void replaceWith(List<PokerCard> cards) {
    state = List<PokerCard>.from(cards);
  }
}

final cardsProvider = StateNotifierProvider<AvailableCards, List<PokerCard>>(
  (ref) => AvailableCards(),
);
