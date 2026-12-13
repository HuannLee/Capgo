import 'package:capgo/features/study/domain/flashcards.dart';
import 'package:capgo/features/study/domain/quiz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 28, 16);

  test(
    'all recall ratings schedule the next local calendar day at fixed intervals',
    () {
      expect(RecallRating.hard.nextReview(now), DateTime(2026, 12, 29));
      expect(RecallRating.fair.nextReview(now), DateTime(2026, 12, 31));
      expect(RecallRating.remembered.nextReview(now), DateTime(2027, 1, 4));
    },
  );

  test(
    'validation and deck metrics include only due cards and remembered days',
    () {
      expect(() => FlashcardDeck.validateTitle('  '), throwsFormatException);
      expect(
        () => FlashcardContent(
          front: 'F',
          back: '',
          tags: [],
          difficulty: FlashcardDifficulty.easy,
        ),
        throwsFormatException,
      );
      final deck = FlashcardDeck(
        id: 'd',
        title: 'Deck',
        rememberedDays: {'2026-12-26', '2026-12-27'},
        cards: [
          for (final rating in RecallRating.values)
            StudyFlashcard(
              id: rating.name,
              content: FlashcardContent(
                front: ' F ',
                back: 'B',
                tags: [' x ', 'x', ''],
                difficulty: FlashcardDifficulty.medium,
              ),
              nextReview: rating == RecallRating.hard
                  ? now
                  : rating.nextReview(now),
              lastRating: rating,
            ),
        ],
      );
      expect(deck.cards.first.content.front, 'F');
      expect(deck.cards.first.content.tags, ['x']);
      expect(deck.due(now).single.id, 'hard');
      expect(deck.streak(now), 2);
      expect(deck.retentionPercent, 33);
    },
  );

  const question = QuizQuestion(
    id: 'q',
    course: 'Course',
    prompt: 'Question',
    options: ['A', 'B'],
    correctIndex: 1,
    explanation: 'Reason',
  );
  test('Quiz counts correct choices and includes unanswered questions', () {
    final attempt = QuizAttempt(
      [question, question, question],
      startedAt: now,
      duration: const Duration(seconds: 30),
    );
    attempt.choose(0, 1, now);
    attempt.choose(1, 0, now);
    attempt.submit();
    expect(attempt.result!.correct, 1);
    expect(attempt.result!.answers, [1, 0, null]);
  });

  test(
    'submit and timeout at the same deadline share one immutable result',
    () {
      for (final timeoutFirst in [true, false]) {
        final attempt = QuizAttempt(
          [question],
          startedAt: now,
          duration: const Duration(seconds: 30),
        );
        attempt.choose(0, 1, now);
        final deadline = attempt.deadline;
        final first = timeoutFirst
            ? attempt.expire(deadline)
            : attempt.submit();
        final second = timeoutFirst
            ? attempt.submit()
            : attempt.expire(deadline);
        expect(identical(first, second), isTrue);
        attempt.choose(0, 0, deadline);
        expect(attempt.result!.answers, [1]);
        expect(attempt.result!.correct, 1);
      }
      final attempt = QuizAttempt(
        [question],
        startedAt: now,
        duration: const Duration(seconds: 30),
      );
      attempt.choose(0, 1, attempt.deadline);
      expect(attempt.result!.correct, 0);
    },
  );
}
