import 'pomodoro.dart' show shiftStudyDay, studyDay;

enum FlashcardDifficulty { easy, medium, hard }

enum RecallRating {
  hard(1),
  fair(3),
  remembered(7);

  const RecallRating(this.days);
  final int days;

  DateTime nextReview(DateTime now) => shiftStudyDay(studyDay(now), days);
}

class FlashcardContent {
  FlashcardContent({
    required String front,
    required String back,
    required Iterable<String> tags,
    required this.difficulty,
  }) : front = front.trim(),
       back = back.trim(),
       tags = List.unmodifiable({
         for (final tag in tags)
           if (tag.trim().isNotEmpty) tag.trim(),
       }) {
    if (this.front.isEmpty || this.back.isEmpty) {
      throw const FormatException('Nhập nội dung cho cả hai mặt thẻ.');
    }
  }

  final String front;
  final String back;
  final List<String> tags;
  final FlashcardDifficulty difficulty;
}

class StudyFlashcard {
  const StudyFlashcard({
    required this.id,
    required this.content,
    required this.nextReview,
    this.lastRating,
  });

  final String id;
  final FlashcardContent content;
  final DateTime nextReview;
  final RecallRating? lastRating;

  bool isDue(DateTime now) => !nextReview.isAfter(now);
}

class FlashcardDeck {
  const FlashcardDeck({
    required this.id,
    required this.title,
    required this.cards,
    required this.rememberedDays,
    this.courseId,
  });

  final String id;
  final String? courseId;
  final String title;
  final List<StudyFlashcard> cards;
  final Set<String> rememberedDays;

  static String validateTitle(String title) {
    final value = title.trim();
    if (value.isEmpty) throw const FormatException('Nhập tên bộ thẻ.');
    return value;
  }

  static String dayKey(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  List<StudyFlashcard> due(DateTime now) =>
      cards.where((card) => card.isDue(now)).toList();

  int get retentionPercent => cards.isEmpty
      ? 0
      : (100 *
                cards
                    .where((card) => card.lastRating == RecallRating.remembered)
                    .length /
                cards.length)
            .round();

  int streak(DateTime now) => rememberedStreak(rememberedDays, now);

  static int rememberedStreak(Set<String> rememberedDays, DateTime now) {
    var day = studyDay(now);
    if (!rememberedDays.contains(dayKey(day))) day = shiftStudyDay(day, -1);
    var count = 0;
    while (rememberedDays.contains(dayKey(day))) {
      count++;
      day = shiftStudyDay(day, -1);
    }
    return count;
  }
}

List<FlashcardDeck> searchFlashcardDecks(
  List<FlashcardDeck> decks,
  String query,
) {
  final normalized = _normalizeSearch(query).trim();
  if (normalized.isEmpty) return decks;
  final terms = normalized.split(RegExp(r'\s+'));
  return decks.where((deck) {
    // The local deck title often holds the subject. Cards supply topic text and labels.
    final fields = [
      deck.title,
      for (final card in deck.cards) ...[
        card.content.front,
        card.content.back,
        ...card.content.tags,
      ],
    ].map(_normalizeSearch).toList();
    return terms.every((term) => fields.any((field) => field.contains(term)));
  }).toList();
}

String _normalizeSearch(String text) {
  var value = text.toLowerCase();
  const letters = {
    'a': 'àáảãạăằắẳẵặâầấẩẫậ',
    'e': 'èéẻẽẹêềếểễệ',
    'i': 'ìíỉĩị',
    'o': 'òóỏõọôồốổỗộơờớởỡợ',
    'u': 'ùúủũụưừứửữự',
    'y': 'ỳýỷỹỵ',
    'd': 'đ',
  };
  for (final entry in letters.entries) {
    value = value.replaceAll(RegExp('[${entry.value}]'), entry.key);
  }
  return value.replaceAll(RegExp(r'[̀-ͯ]'), '');
}

abstract interface class FlashcardRepository {
  Future<List<FlashcardDeck>> decks(String userId);
  Future<void> createDeck(
    String userId,
    String title, {
    String? courseId,
    String? deckId,
  });
  Future<void> remove(String userId, String deckId, {String? cardId});
  Future<void> saveCard(
    String userId,
    String deckId,
    FlashcardContent content, {
    String? cardId,
  });
  Future<void> rate(
    String userId,
    String deckId,
    String cardId,
    RecallRating rating,
    DateTime now,
  );
}
