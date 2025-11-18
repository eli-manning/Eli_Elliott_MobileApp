import 'package:csc322_starter_app/models/card.dart';
import 'package:csc322_starter_app/screens/general/game/widgets/widget_poker_card.dart';
import 'package:flutter/material.dart';
import 'package:poker_solver/hand.dart';

class ShowdownCard extends StatelessWidget {
  const ShowdownCard({super.key, required this.hands});

  final List<Hand> hands;

  /// Convert solver Card (as string, e.g., "As", "Td") → PokerCard
  PokerCard convertSolverCardFromString(String cardStr) {
    if (cardStr.length < 2) return PokerCard(rank: '?', suit: 'unknown');

    final rankChar = cardStr[0].toUpperCase();
    final suitChar = cardStr.substring(1).toLowerCase();

    const suitMap = {
      's': 'spades',
      'h': 'hearts',
      'd': 'diamonds',
      'c': 'clubs',
    };

    return PokerCard(
      rank: rankChar,
      suit: suitMap[suitChar] ?? 'unknown',
    );
  }

  /// Builds a Row widget for a single hand
  Widget buildHandRow(Hand hand) {
    // If hand.cards is null, fallback to empty list
    final cards = hand.cards ?? [];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(hand.name),
        const SizedBox(width: 12),
        // Map each solver card to WidgetPokerCard
        for (final solverCard in cards)
          WidgetPokerCard(
            card: convertSolverCardFromString(solverCard.toString()),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Use spread operator to insert each hand row
            ...hands.map(buildHandRow),
          ],
        ),
      ),
    );
  }
}
