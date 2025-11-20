import 'package:csc322_starter_app/models/card.dart';
import 'package:csc322_starter_app/screens/general/game/widgets/widget_poker_card.dart';
import 'package:flutter/material.dart';

class CardsSection extends StatelessWidget {
  const CardsSection({
    required this.title,
    required this.cards,
    this.faceDownLimit,
    this.playerHand = false,
    super.key,
  });

  final String title;
  final List<PokerCard> cards;
  final int? faceDownLimit;
  final bool playerHand;

  @override
  Widget build(BuildContext context) {
    // layout constants
    const rowGap = 8.0;
    const itemSpacing = 4.0; // Padding around each card (top/bottom/left/right)
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    final titleFontSize = (titleStyle?.fontSize ?? 16.0);
    final titleHeight = titleFontSize * 1.6; // ~1 line
    const titleGap = 8.0;

    // Use your widget's canonical sizes; table a bit smaller
    final targetCardHeight = playerHand
        ? WidgetPokerCard.emphasizedHeight
        : WidgetPokerCard.regularHeight * 0.90; // tweak if you want
    final cardAspect =
        WidgetPokerCard.regularWidth / WidgetPokerCard.regularHeight;

    final bool twoRows = cards.length == 5;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Height left for cards area
        final remainingForBody =
            (constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : double.infinity) -
            titleHeight -
            titleGap;

        // rows height budget (if tight, we’ll auto-shrink card height)
        final rows = twoRows ? 2 : 1;
        final availableRowArea = remainingForBody - (twoRows ? rowGap : 0.0);

        // Each row’s height must include the card plus its vertical padding
        // We’ll solve for the max card height that fits.
        final maxCardHeightFromConstraints =
            availableRowArea.isFinite && availableRowArea > 0
            ? (availableRowArea / rows) - itemSpacing
            : targetCardHeight;

        // Final per-card height = min(target, what fits)
        final cardH =
            maxCardHeightFromConstraints.isFinite &&
                maxCardHeightFromConstraints > 0
            ? (maxCardHeightFromConstraints < targetCardHeight
                  ? maxCardHeightFromConstraints
                  : targetCardHeight)
            : targetCardHeight;

        Widget buildCard(int index) {
          final faceDown = faceDownLimit != null && index >= faceDownLimit!;
          return Padding(
            padding: const EdgeInsets.all(itemSpacing / 2),
            child: SizedBox(
              height: cardH,
              width: cardH * cardAspect,
              child: WidgetPokerCard(
                card: cards[index],
                emphasize: playerHand, // keep your typography difference
                height: cardH, // force size to avoid overflow
                width: cardH * cardAspect,
                faceDown: faceDown,
              ),
            ),
          );
        }

        Widget body() {
          if (cards.isEmpty) {
            return Center(
              child: Text(
                faceDownLimit == null
                    ? 'No cards drawn yet.'
                    : 'No cards on the table yet.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            );
          }

          if (twoRows) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [for (int i = 0; i < 3; i++) buildCard(i)],
                ),
                const SizedBox(height: rowGap),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [for (int i = 3; i < 5; i++) buildCard(i)],
                ),
              ],
            );
          }

          // single centered row; Wrap gives graceful behavior on narrow widths
          return Wrap(
            alignment: WrapAlignment.center,
            spacing: itemSpacing,
            runSpacing: rowGap,
            children: [for (int i = 0; i < cards.length; i++) buildCard(i)],
          );
        }

        // Give the card area an exact height budget to prevent internal Column overflow.
        final bodyHeight =
            rows * (cardH + itemSpacing) + (twoRows ? rowGap : 0.0);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: titleHeight,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  style: titleStyle,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(height: titleGap),
            SizedBox(
              height: bodyHeight,
              child: Center(child: body()),
            ),
          ],
        );
      },
    );
  }
}
