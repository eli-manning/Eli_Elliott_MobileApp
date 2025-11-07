import 'package:csc322_starter_app/models/card.dart';
import 'package:csc322_starter_app/screens/general/game/widgets/widget_poker_card.dart';
import 'package:flutter/material.dart';

class CardsSection extends StatelessWidget {
  const CardsSection({
    required this.title,
    required this.cards,
    this.faceDownLimit,
    super.key,
  });

  final String title;
  final List<PokerCard> cards;
  final int? faceDownLimit;

  @override
  Widget build(BuildContext context) {
    final body = cards.isEmpty
        ? Center(
            child: Text(
              faceDownLimit == null ? 'No cards drawn yet.' : 'No cards on the table yet.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          )
        : ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: cards.length,
            padding: const EdgeInsets.symmetric(horizontal: 1),
            separatorBuilder: (_, __) => const SizedBox(width: 2),
            itemBuilder: (context, index) {
              final card = cards[index];
              final faceDown = faceDownLimit != null && index >= faceDownLimit!;
              return Center(
                child: WidgetPokerCard(
                  card: card,
                  width: WidgetPokerCard.emphasizedWidth,
                  height: WidgetPokerCard.emphasizedHeight,
                  faceDown: faceDown,
                ),
              );
            },
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: WidgetPokerCard.emphasizedHeight + 16,
          child: body,
        ),
      ],
    );
  }
}
