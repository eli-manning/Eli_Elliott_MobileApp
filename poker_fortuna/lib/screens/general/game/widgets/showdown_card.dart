import 'package:csc322_starter_app/models/card.dart';
import 'package:csc322_starter_app/screens/general/game/widgets/widget_poker_card.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class ShowdownCard extends StatelessWidget {
  const ShowdownCard({
    super.key,
    required this.results,
    required this.potAmount,
    required this.tableCards,
    required this.playerHands,
  });

  final List<Map<String, dynamic>> results;
  final int potAmount;
  final List<PokerCard> tableCards;
  final Map<String, List<PokerCard>> playerHands;

  List<PokerCard> get _boardCards => tableCards.take(5).toList();

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) return const SizedBox.shrink();

    final winners = results
        .where((result) => result['isWinner'] == true)
        .toList();
    final title = winners.isEmpty
        ? 'Showdown'
        : winners.length == 1
        ? '${winners.first['displayName']} wins the pot!'
        : 'Split pot: ${winners.map((e) => e['displayName']).join(', ')}';

    final board = _boardCards;

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double maxHeight = constraints.maxHeight * 0.85;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Material(
                color: Theme.of(context).colorScheme.surface,
                elevation: 20,
                borderRadius: BorderRadius.circular(28),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          const Icon(
                            FontAwesomeIcons.coins,
                            size: 18,
                            color: Colors.amber,
                          ),
                          Text(
                            ' ${potAmount > 0 ? potAmount : 0}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final card in board)
                              WidgetPokerCard(
                                card: card,
                                width: WidgetPokerCard.regularWidth * 0.6,
                                height: WidgetPokerCard.regularHeight * 0.6,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: maxHeight,
                          minHeight: 120,
                        ),
                        child: ScrollConfiguration(
                          behavior: ScrollConfiguration.of(context).copyWith(
                            dragDevices: {
                              PointerDeviceKind.touch,
                              PointerDeviceKind.mouse,
                            },
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: results.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final result = results[index];
                              final hand =
                                  playerHands[result['userId']] ?? const [];
                              return _PlayerShowdownRow(
                                result: result,
                                holeCards: hand.take(2).toList(),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PlayerShowdownRow extends StatelessWidget {
  const _PlayerShowdownRow({required this.result, required this.holeCards});

  final Map<String, dynamic> result;
  final List<PokerCard> holeCards;

  @override
  Widget build(BuildContext context) {
    final bool isWinner = result['isWinner'] == true;
    final bool hasFolded = result['hasFolded'] == true;
    final bool showCards = result['showCards'] == true;

    final String name =
        (result['displayName'] as String?)?.trim().isEmpty ?? true
        ? 'Player'
        : result['displayName'] as String;

    final Color badgeColor = isWinner
        ? Theme.of(context).colorScheme.tertiaryContainer
        : Theme.of(context).colorScheme.surfaceContainerHighest;

    return Container(
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isWinner
              ? Theme.of(context).colorScheme.tertiary
              : Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasFolded
                      ? 'Folded'
                      : showCards
                      ? (result['handName'] as String?) ?? 'Hand unavailable'
                      : 'Cards hidden',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (!hasFolded && showCards)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      (result['handDescription'] as String?) ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _HoleCards(
                  cards: holeCards,
                  revealCards: showCards && !hasFolded,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 32,
            child: Align(
              alignment: Alignment.topRight,
              child: isWinner
                  ? Icon(
                      Icons.emoji_events,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20,
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _HoleCards extends StatelessWidget {
  const _HoleCards({required this.cards, required this.revealCards});

  final List<PokerCard> cards;
  final bool revealCards;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) {
      return Text('No cards', style: Theme.of(context).textTheme.bodySmall);
    }

    return Row(
      children: [
        for (int i = 0; i < 2; i++)
          Padding(
            padding: EdgeInsets.only(right: i == 0 ? 8 : 0),
            child: WidgetPokerCard(
              card: cards.length > i ? cards[i] : cards.first,
              width: WidgetPokerCard.regularWidth * 0.7,
              height: WidgetPokerCard.regularHeight * 0.7,
              faceDown: !revealCards,
            ),
          ),
      ],
    );
  }
}
