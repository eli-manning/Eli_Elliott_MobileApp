class QuizQuestion {
  const QuizQuestion(
    this.question,
    this.answers,
    this.correctIndex,
    this.explanation,
  );

  final String question;
  final List<String> answers;
  final int correctIndex;
  final String explanation;
}

final Map<int, List<QuizQuestion>> _quizQuestions = {
  1: const [
    QuizQuestion(
      'In Ephesians 1, what has God blessed us with in Christ?',
      [
        'Material wealth',
        'Every spiritual blessing',
        'Earthly power',
        'Long life',
      ],
      1,
      'Ephesians 1:3 says we are blessed with "every spiritual blessing in the heavenly places."',
    ),
    QuizQuestion(
      'According to Ephesians 1:4, when were we chosen by God?',
      [
        'When we were born',
        'When we first believed',
        'Before the foundation of the world',
        'At the cross',
      ],
      2,
      'God chose us "before the foundation of the world, that we should be holy and blameless before him."',
    ),
    QuizQuestion(
      'What is the purpose of God choosing us according to Ephesians 1:4?',
      [
        'To be wealthy',
        'To be famous',
        'To be holy and blameless',
        'To be powerful',
      ],
      2,
      'God chose us "that we should be holy and blameless before him."',
    ),
  ],
  2: const [
    QuizQuestion(
      'What were we dead in according to Ephesians 2:1?',
      ['Poverty', 'Trespasses and sins', 'Ignorance', 'Fear'],
      1,
      'We were "dead in the trespasses and sins in which you once walked."',
    ),
    QuizQuestion(
      'How are we saved according to Ephesians 2:8?',
      [
        'By works',
        'By grace through faith',
        'By keeping the law',
        'By religious rituals',
      ],
      1,
      '"For by grace you have been saved through faith. And this is not your own doing; it is the gift of God."',
    ),
    QuizQuestion(
      'What are we created for in Christ Jesus?',
      ['Comfort', 'Good works', 'Wealth', 'Fame'],
      1,
      '"For we are his workmanship, created in Christ Jesus for good works."',
    ),
  ],
  3: const [
    QuizQuestion(
      'What did Christ break down between Jews and Gentiles?',
      [
        'Cultural barriers',
        'The dividing wall of hostility',
        'Language differences',
        'Economic systems',
      ],
      1,
      'Christ "has broken down in his flesh the dividing wall of hostility" (Ephesians 2:14).',
    ),
    QuizQuestion(
      'What are believers called in Ephesians 2:19?',
      [
        'Strangers and aliens',
        'Fellow citizens with the saints',
        'Outsiders',
        'Visitors',
      ],
      1,
      'You are "fellow citizens with the saints and members of the household of God."',
    ),
    QuizQuestion(
      'What is being built together in Ephesians 2:22?',
      [
        'A physical temple',
        'A dwelling place for God by the Spirit',
        'A political movement',
        'A social club',
      ],
      1,
      'Believers are "being built together into a dwelling place for God by the Spirit."',
    ),
  ],
  4: const [
    QuizQuestion(
      'What are we urged to walk in according to Ephesians 4:1?',
      [
        'A manner worthy of the calling',
        'Success and comfort',
        'Fame and recognition',
        'Power and influence',
      ],
      0,
      'We are urged to "walk in a manner worthy of the calling."',
    ),
    QuizQuestion(
      'Which virtues are mentioned in Ephesians 4:2?',
      [
        'Strength and courage',
        'Humility, gentleness, patience, love',
        'Wisdom and knowledge',
        'Faith and hope',
      ],
      1,
      'Paul highlights humility, gentleness, patience, and love.',
    ),
    QuizQuestion(
      'What gift is given to equip the saints according to Ephesians 4:11-12?',
      [
        'Spiritual gifts',
        'Church buildings',
        'Financial wealth',
        'Political power',
      ],
      0,
      'Christ gave apostles, prophets, evangelists, pastors, and teachers to equip the saints.',
    ),
  ],
  5: const [
    QuizQuestion(
      'What are believers called to walk in according to Ephesians 5:2?',
      [
        'Wisdom',
        'Love',
        'Fear',
        'Strength',
      ],
      1,
      'We are called to "walk in love, as Christ loved us."',
    ),
    QuizQuestion(
      'What are believers called in Ephesians 5:8?',
      [
        'Children of darkness',
        'Children of light',
        'Children of the world',
        'Children of wisdom',
      ],
      1,
      'We are called to "walk as children of light."',
    ),
    QuizQuestion(
      'What does Paul instruct concerning drunkenness in Ephesians 5:18?',
      [
        'Avoid it occasionally',
        'Be filled with the Spirit instead',
        'Drink moderately',
        'Ignore it',
      ],
      1,
      'Paul says, "Do not get drunk with wine... but be filled with the Spirit."',
    ),
  ],
  6: const [
    QuizQuestion(
      'According to Ephesians 6:11, why must believers put on the whole armor of God?',
      [
        'To inspire others',
        'To stand against the schemes of the devil',
        'To gain spiritual gifts',
        'To earn salvation',
      ],
      1,
      'We put on the armor "to stand against the schemes of the devil."',
    ),
    QuizQuestion(
      'Which piece of armor is associated with faith?',
      [
        'Helmet',
        'Shield',
        'Sword',
        'Belt',
      ],
      1,
      'Faith corresponds to the shield (Ephesians 6:16).',
    ),
    QuizQuestion(
      'What is the sword of the Spirit according to Ephesians 6:17?',
      [
        'Prayer',
        'The Word of God',
        'Faith',
        'Salvation',
      ],
      1,
      'The sword of the Spirit is "the word of God."',
    ),
  ],
};

List<QuizQuestion> questionsForLevel(int level) =>
    _quizQuestions[level] ?? const [];
