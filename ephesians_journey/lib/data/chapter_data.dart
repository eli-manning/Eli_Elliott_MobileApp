import 'package:flutter/material.dart';

import '../utils/chapter_palette.dart';

class ChapterToken {
  const ChapterToken({required this.name, required this.description});

  final String name;
  final String description;
}

class ChapterIntro {
  const ChapterIntro({
    required this.title,
    required this.verse,
    required this.excerpt,
    required this.token,
  });

  final String title;
  final String verse;
  final String excerpt;
  final ChapterToken token;

  Color themeColor(int level) => chapterColor(level);
}

class ChapterStudyContent {
  const ChapterStudyContent({
    required this.scripture,
    required this.themes,
    required this.application,
  });

  final String scripture;
  final List<String> themes;
  final String application;
}

final Map<int, ChapterIntro> _chapterIntros = {
  1: const ChapterIntro(
    title: 'Spiritual Blessings',
    verse: 'Ephesians 1:3-14',
    excerpt:
        'Blessed be the God and Father of our Lord Jesus Christ, who has blessed us in Christ with every spiritual blessing in the heavenly places, even as he chose us in him before the foundation of the world, that we should be holy and blameless before him.',
    token: ChapterToken(
      name: 'Divine Wisdom 📜',
      description: 'Understanding of God\'s eternal plan',
    ),
  ),
  2: const ChapterIntro(
    title: 'Grace and Salvation',
    verse: 'Ephesians 2:1-10',
    excerpt:
        'For by grace you have been saved through faith. And this is not your own doing; it is the gift of God, not a result of works, so that no one may boast. For we are his workmanship, created in Christ Jesus for good works.',
    token: ChapterToken(
      name: 'Amazing Grace 🌿',
      description: 'The gift of salvation through faith',
    ),
  ),
  3: const ChapterIntro(
    title: 'Unity in Christ',
    verse: 'Ephesians 2:11-22',
    excerpt:
        'For he himself is our peace, who has made us both one and has broken down in his flesh the dividing wall of hostility. So then you are no longer strangers and aliens, but you are fellow citizens with the saints and members of the household of God.',
    token: ChapterToken(
      name: 'Sacred Unity ⚓',
      description: 'Peace between Jews and Gentiles in Christ',
    ),
  ),
  4: const ChapterIntro(
    title: 'Walk Worthy',
    verse: 'Ephesians 4:1-16',
    excerpt:
        'I therefore, a prisoner for the Lord, urge you to walk in a manner worthy of the calling to which you have been called, with all humility and gentleness, with patience, bearing with one another in love, eager to maintain the unity of the Spirit in the bond of peace.',
    token: ChapterToken(
      name: 'Holy Calling 🕯',
      description: 'Living worthy of our divine calling',
    ),
  ),
  5: const ChapterIntro(
    title: 'Imitators of God',
    verse: 'Ephesians 5:1-21',
    excerpt:
        'Therefore be imitators of God, as beloved children. And walk in love, as Christ loved us and gave himself up for us, a fragrant offering and sacrifice to God. For at one time you were darkness, but now you are light in the Lord. Walk as children of light.',
    token: ChapterToken(
      name: 'Divine Love ❤️',
      description: 'Walking in love as Christ loved us',
    ),
  ),
  6: const ChapterIntro(
    title: 'Armor of God',
    verse: 'Ephesians 6:10-20',
    excerpt:
        'Finally, be strong in the Lord and in the strength of his might. Put on the whole armor of God, that you may be able to stand against the schemes of the devil. Pray at all times in the Spirit, with all prayer and supplication.',
    token: ChapterToken(
      name: 'Spiritual Armor 🛡',
      description: 'God\'s protection for spiritual warfare',
    ),
  ),
};

final Map<int, ChapterStudyContent> _chapterStudyContent = {
  1: const ChapterStudyContent(
    scripture:
        'Blessed be the God and Father of our Lord Jesus Christ, who has blessed us in Christ with every spiritual blessing in the heavenly places, even as he chose us in him before the foundation of the world, that we should be holy and blameless before him. In love he predestined us for adoption to himself as sons through Jesus Christ, according to the purpose of his will, to the praise of his glorious grace, with which he has blessed us in the Beloved.',
    themes: [
      'God\'s eternal election and predestination',
      'Spiritual blessings in heavenly realms',
      'Adoption as God\'s children through Christ',
      'Redemption and forgiveness through his blood',
      'The mystery of God\'s will revealed',
    ],
    application:
        'Reflect on the incredible spiritual blessings you have in Christ. Remember that your salvation is part of God\'s eternal plan, chosen before creation. Live today with the confidence that you are adopted, redeemed, and sealed by the Holy Spirit.',
  ),
  2: const ChapterStudyContent(
    scripture:
        'And you were dead in the trespasses and sins in which you once walked, following the course of this world, following the prince of the power of the air, the spirit that is now at work in the sons of disobedience. But God, being rich in mercy, because of the great love with which he loved us, even when we were dead in our trespasses, made us alive together with Christ—by grace you have been saved.',
    themes: [
      'Spiritual death and separation from God',
      'God\'s rich mercy and great love',
      'Salvation by grace through faith',
      'Created for good works in Christ',
      'The gift of God, not of works',
    ],
    application:
        'Remember that your salvation is entirely God\'s work. You were spiritually dead, but God made you alive in Christ. Walk in the good works God prepared for you, not to earn salvation, but as a response to His amazing grace.',
  ),
  3: const ChapterStudyContent(
    scripture:
        'For he himself is our peace, who has made us both one and has broken down in his flesh the dividing wall of hostility by abolishing the law of commandments expressed in ordinances, that he might create in himself one new man in place of the two, so making peace, and might reconcile us both to God in one body through the cross, thereby killing the hostility.',
    themes: [
      'Christ as our peace and unifier',
      'Breaking down walls of hostility',
      'One new humanity in Christ',
      'Reconciliation to God and each other',
      'The household of God built together',
    ],
    application:
        'Embrace the unity we have in Christ across all human divisions. Actively work to maintain the unity of the Spirit in your relationships and church community. Remember that in Christ, we are all one family.',
  ),
  4: const ChapterStudyContent(
    scripture:
        'I therefore, a prisoner for the Lord, urge you to walk in a manner worthy of the calling to which you have been called, with all humility and gentleness, with patience, bearing with one another in love, eager to maintain the unity of the Spirit in the bond of peace.',
    themes: [
      'Walking worthy of our calling',
      'Virtues for Christian living',
      'Maintaining spiritual unity',
      'Diversity of spiritual gifts',
      'Growing into maturity in Christ',
    ],
    application:
        'Examine your daily life to ensure it reflects your high calling in Christ. Practice humility, gentleness, and patience in relationships. Use your spiritual gifts to build up the body of Christ and help others grow to maturity.',
  ),
  5: const ChapterStudyContent(
    scripture:
        'Therefore be imitators of God, as beloved children. And walk in love, as Christ loved us and gave himself up for us, a fragrant offering and sacrifice to God. For at one time you were darkness, but now you are light in the Lord. Walk as children of light.',
    themes: [
      'Imitating God as His children',
      'Walking in love as Christ loved',
      'Living as children of light',
      'Being filled with the Spirit',
      'Thankfulness and worship',
    ],
    application:
        'As God\'s beloved children, imitate His character in your daily life. Let Christ\'s sacrificial love be your model for how to treat others. Walk in the light by rejecting darkness and letting your life shine with truth and goodness.',
  ),
  6: const ChapterStudyContent(
    scripture:
        'Finally, be strong in the Lord and in the strength of his might. Put on the whole armor of God, that you may be able to stand against the schemes of the devil. For we do not wrestle against flesh and blood, but against the rulers, against the authorities, against the cosmic powers over this present darkness, against the spiritual forces of evil in the heavenly places.',
    themes: [
      'Strength in the Lord\'s might',
      'The whole armor of God',
      'Spiritual warfare reality',
      'Standing firm against evil',
      'Prayer as essential weapon',
    ],
    application:
        'Recognize the spiritual nature of your struggles and depend on God\'s strength, not your own. Daily put on each piece of the spiritual armor through prayer and obedience. Stay alert in prayer for yourself and all believers.',
  ),
};

ChapterIntro chapterIntroForLevel(int level) =>
    _chapterIntros[level] ?? _chapterIntros[1]!;

ChapterStudyContent chapterStudyContentForLevel(int level) =>
    _chapterStudyContent[level] ?? _chapterStudyContent[1]!;

ChapterToken chapterTokenForLevel(int level) =>
    chapterIntroForLevel(level).token;

Iterable<int> get availableChapters => _chapterIntros.keys;
