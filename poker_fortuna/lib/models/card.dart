class PokerCard {
  final String suit;
  final String rank;

  PokerCard({required this.suit, required this.rank});

  Map<String, dynamic> toJson() {
    return {'suit': suit, 'rank': rank};
  }

  factory PokerCard.fromJson(Map<String, dynamic> json) {
    return PokerCard(
      suit: json['suit'] as String,
      rank: json['rank'] as String,
    );
  }

  @override
  String toString() {
    return '$rank of $suit';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PokerCard && suit == other.suit && rank == other.rank;
  }

  @override
  int get hashCode => Object.hash(suit, rank);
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
