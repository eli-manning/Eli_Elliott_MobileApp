import 'package:csc322_starter_app/models/card.dart';
import 'package:flutter_riverpod/legacy.dart';

class TableCards extends StateNotifier<List<PokerCard>> {
  TableCards() : super([]);

  void addCard(PokerCard card) {
    state = [...state, card];
  }

  void replaceWith(List<PokerCard> newCards) {
    state = [...newCards];
  }

  void reset() {
    state = [];
  }
}

final tableCardProvider = StateNotifierProvider<TableCards, List<PokerCard>>(
  (ref) => TableCards(),
);
