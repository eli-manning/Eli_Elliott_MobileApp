class PokerCard {
  final String suit;
  final String rank;

  PokerCard({required this.suit, required this.rank});

  @override
  String toString() {
    return '$rank of $suit';
  }
}
enum Suit {
  hearts,
  diamonds,
  clubs,
  spades,
}
enum Rank {
  two,
  three,
  four,
  five,
  six,
  seven,
  eight,
  nine,
  ten,
  jack,
  queen,
  king,
  ace,
}