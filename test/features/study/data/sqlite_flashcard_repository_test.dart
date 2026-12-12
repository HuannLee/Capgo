import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/features/study/data/sqlite_flashcard_repository.dart';
import 'package:capgo/features/study/domain/flashcards.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite/sqflite.dart';

class _AppDb extends Mock implements AppDatabase {}

class _Db extends Mock implements Database {}

class _Transaction extends Mock implements Transaction {}

void main() {
  test(
    'create, update, rate and reopen a card with account-scoped queries',
    () async {
      registerFallbackValue((Transaction _) async {});
      registerFallbackValue((Transaction _) async => <FlashcardDeck>[]);
      final app = _AppDb();
      final db = _Db();
      final txn = _Transaction();
      when(() => app.database).thenAnswer((_) async => db);
      when(() => db.transaction<void>(any())).thenAnswer(
        (call) =>
            (call.positionalArguments.single
                as Future<void> Function(Transaction))(txn),
      );
      when(() => db.transaction<List<FlashcardDeck>>(any())).thenAnswer(
        (call) =>
            (call.positionalArguments.single
                as Future<List<FlashcardDeck>> Function(Transaction))(txn),
      );

      final deck = <String, Object?>{};
      final card = <String, Object?>{};
      final days = <Map<String, Object?>>[];
      when(() => db.insert('flashcard_decks_local', any())).thenAnswer((
        call,
      ) async {
        deck.addAll(call.positionalArguments[1] as Map<String, Object?>);
        return 1;
      });
      final first = SqliteFlashcardRepository(app);
      await first.createDeck('owner', '  Algebra  ');
      final deckId = deck['id'] as String;
      when(
        () => txn.query(
          'flashcard_decks_local',
          columns: ['id'],
          where: 'user_id = ? AND id = ?',
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer((call) async {
        final args = call.namedArguments[#whereArgs] as List;
        return args[0] == deck['user_id'] && args[1] == deck['id']
            ? [deck]
            : [];
      });
      when(() => txn.insert('flashcards_local', any())).thenAnswer((
        call,
      ) async {
        card.addAll(call.positionalArguments[1] as Map<String, Object?>);
        return 1;
      });
      final original = FlashcardContent(
        front: 'Matrix',
        back: 'Definition',
        tags: [],
        difficulty: FlashcardDifficulty.medium,
      );
      await expectLater(
        first.saveCard('other', deckId, original),
        throwsStateError,
      );
      await first.saveCard('owner', deckId, original);
      final cardId = card['id'] as String;

      when(
        () => db.update(
          'flashcards_local',
          any(),
          where: 'user_id = ? AND deck_id = ? AND id = ?',
          whereArgs: ['owner', deckId, cardId],
        ),
      ).thenAnswer((call) async {
        card.addAll(call.positionalArguments[1] as Map<String, Object?>);
        return 1;
      });
      await first.saveCard(
        'owner',
        deckId,
        FlashcardContent(
          front: 'Matrix edited',
          back: 'Rectangular array',
          tags: ['math'],
          difficulty: FlashcardDifficulty.hard,
        ),
        cardId: cardId,
      );
      final now = DateTime.now();
      when(
        () => txn.update(
          'flashcards_local',
          any(),
          where:
              'user_id = ? AND deck_id = ? AND id = ? AND next_review_at <= ?',
          whereArgs: ['owner', deckId, cardId, now.millisecondsSinceEpoch],
        ),
      ).thenAnswer((call) async {
        if ((card['next_review_at'] as int) > now.millisecondsSinceEpoch) {
          return 0;
        }
        card.addAll(call.positionalArguments[1] as Map<String, Object?>);
        return 1;
      });
      when(
        () => txn.insert(
          'flashcard_review_days_local',
          any(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        ),
      ).thenAnswer((call) async {
        days.add(call.positionalArguments[1] as Map<String, Object?>);
        return 1;
      });
      await first.rate('owner', deckId, cardId, RecallRating.remembered, now);
      await expectLater(
        first.rate('owner', deckId, cardId, RecallRating.remembered, now),
        throwsStateError,
      );

      const tables = {
        'flashcard_decks_local': 'title COLLATE NOCASE, id',
        'flashcards_local': 'next_review_at, id',
        'flashcard_review_days_local': null,
      };
      final data = {
        'flashcard_decks_local': [deck],
        'flashcards_local': [card],
        'flashcard_review_days_local': days,
      };
      for (final table in tables.entries) {
        when(
          () => txn.query(
            table.key,
            where: 'user_id = ?',
            whereArgs: any(named: 'whereArgs'),
            orderBy: table.value,
          ),
        ).thenAnswer((call) async {
          final args = call.namedArguments[#whereArgs] as List;
          return data[table.key]!
              .where((row) => row['user_id'] == args.single)
              .toList();
        });
      }
      final reopened = SqliteFlashcardRepository(app);
      expect(await reopened.decks('other'), isEmpty);
      final readDeck = (await reopened.decks('owner')).single;
      final readCard = readDeck.cards.single;
      expect(readDeck.title, 'Algebra');
      expect(readCard.content.front, 'Matrix edited');
      expect(readCard.content.back, 'Rectangular array');
      expect(readCard.content.tags, ['math']);
      expect(readCard.content.difficulty, FlashcardDifficulty.hard);
      expect(readCard.lastRating, RecallRating.remembered);
      expect(readCard.nextReview, RecallRating.remembered.nextReview(now));
      expect(readDeck.streak(now), 1);
      expect(readDeck.retentionPercent, 100);
    },
  );
}
