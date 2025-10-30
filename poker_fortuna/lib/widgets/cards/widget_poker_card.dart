import 'package:csc322_starter_app/models/card.dart';
import 'package:flutter/material.dart';

class WidgetPokerCard extends StatelessWidget {
  const WidgetPokerCard({
    super.key,
    required this.card,
    this.emphasize = false,
    this.width,
    this.height,
  });

  final PokerCard card;
  final bool emphasize;
  final double? width;
  final double? height;

  static const double regularWidth = 60.0;
  static const double regularHeight = 88.0;
  static const double emphasizedWidth = 72.0;
  static const double emphasizedHeight = 104.0;

  static const Map<String, String> _suitSymbols = {
    'hearts': '♥',
    'diamonds': '♦',
    'clubs': '♣',
    'spades': '♠',
  };

  static const Map<String, Color> _suitColors = {
    'hearts': Color(0xFFE53935),
    'diamonds': Color(0xFFE53935),
    'clubs': Color(0xFF1D1D1F),
    'spades': Color(0xFF1D1D1F),
  };

  String _formatRank(String rank) {
    if (rank.length <= 1) return rank.toUpperCase();
    if (rank.toLowerCase() == 'jack') return 'J';
    if (rank.toLowerCase() == 'queen') return 'Q';
    if (rank.toLowerCase() == 'king') return 'K';
    if (rank.toLowerCase() == 'ace') return 'A';
    return rank.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final suitKey = card.suit.toLowerCase();
    final displayRank = _formatRank(card.rank);
    final symbol = _suitSymbols[suitKey] ?? '❔';
    final color =
        _suitColors[suitKey] ?? Theme.of(context).colorScheme.onSurface;

    final rankStyle =
        (emphasize
                ? Theme.of(context).textTheme.displaySmall
                : Theme.of(context).textTheme.headlineSmall)
            ?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            );

    final suitStyle =
        (emphasize
                ? Theme.of(context).textTheme.headlineMedium
                : Theme.of(context).textTheme.titleLarge)
            ?.copyWith(color: color);

    final cardWidth = width ?? (emphasize ? emphasizedWidth : regularWidth);
    final cardHeight = height ?? (emphasize ? emphasizedHeight : regularHeight);

    return SizedBox(
      width: cardWidth,
      height: cardHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(displayRank, style: rankStyle),
              const Spacer(),
              Text(symbol, style: suitStyle),
            ],
          ),
        ),
      ),
    );
  }
}
