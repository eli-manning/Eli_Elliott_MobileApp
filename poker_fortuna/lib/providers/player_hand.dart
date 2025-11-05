import 'package:csc322_starter_app/models/card.dart';
import 'package:flutter_riverpod/legacy.dart';

class PlayerHand extends StateNotifier<List<PokerCard>> {
  PlayerHand() : super([]);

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

final playerHandProvider = StateNotifierProvider<PlayerHand, List<PokerCard>>(
  (ref) => PlayerHand(),
);
