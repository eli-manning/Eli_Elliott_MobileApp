import 'package:csc322_starter_app/models/card.dart';
import 'package:flutter/material.dart';

class WidgetPokerCard extends StatelessWidget {
  const WidgetPokerCard({
    super.key,
    required this.card,
    this.emphasize = false,
    this.width,
    this.height,
    this.faceDown = false,
    this.showdown = false,
  });

  final PokerCard card;
  final bool emphasize;
  final double? width;
  final double? height;
  final bool faceDown;
  final bool showdown;

  static const double regularWidth = 100.0;
  static const double regularHeight = 128.0;
  static const double emphasizedWidth = 110.0;
  static const double emphasizedHeight = 142.0;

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
    final cardWidth = width ?? (emphasize ? emphasizedWidth : regularWidth);
    final cardHeight = height ?? (emphasize ? emphasizedHeight : regularHeight);

    if (faceDown) {
      return SizedBox(
        width: cardWidth,
        height: cardHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [Color(0xFF3F51B5), Color(0xFF673AB7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 10,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.star,
              color: Colors.white.withValues(alpha: 0.8),
              size: emphasize ? 32 : 26,
            ),
          ),
        ),
      );
    }

    final suitKey = card.suit.toLowerCase();
    final displayRank = _formatRank(card.rank);
    final symbol = _suitSymbols[suitKey] ?? '❔';
    final color =
        _suitColors[suitKey] ?? Theme.of(context).colorScheme.onSurface;

    // Scale typography based on the actual card width so small cards
    // (like in showdown) don't overflow.
    final double scale = cardWidth / regularWidth;

    final baseRankTextStyle = showdown
        ? Theme.of(context).textTheme.headlineSmall
        : Theme.of(context).textTheme.headlineLarge;

    final baseSuitTextStyle = Theme.of(context).textTheme.headlineLarge;

    final rankStyle = baseRankTextStyle?.copyWith(
      color: color,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.5,
      fontSize: (baseRankTextStyle.fontSize ?? 32) * scale,
    );

    final suitStyle = baseSuitTextStyle?.copyWith(
      color: color,
      fontSize: (baseSuitTextStyle.fontSize ?? 32) * scale,
    );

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
              color: Colors.black.withValues(alpha: 0.12),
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
