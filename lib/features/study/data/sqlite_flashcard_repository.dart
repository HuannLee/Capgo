import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/flashcards.dart';

class SqliteFlashcardRepository implements FlashcardRepository {
  SqliteFlashcardRepository(this._database);

  final AppDatabase _database;
  static const _decks = 'flashcard_decks_local';
  static const _cards = 'flashcards_local';
  static const _days = 'flashcard_review_days_local';

  @override
  Future<List<FlashcardDeck>> decks(String userId) async {
    final db = await _database.database;
    return db.transaction((txn) async {
      final decks = await txn.query(
        _decks,
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'title COLLATE NOCASE, id',
      );
      final cards = await txn.query(
        _cards,
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'next_review_at, id',
      );
      final days = await txn.query(
        _days,
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      final cardsByDeck = <String, List<StudyFlashcard>>{};
      for (final row in cards) {
        (cardsByDeck[row['deck_id'] as String] ??= []).add(_readCard(row));
      }
      final daysByDeck = <String, Set<String>>{};
      for (final row in days) {
        (daysByDeck[row['deck_id'] as String] ??= {}).add(
          row['study_day'] as String,
        );
      }
      return [
        for (final row in decks)
          FlashcardDeck(
            id: row['id'] as String,
            title: row['title'] as String,
            cards: cardsByDeck[row['id']] ?? const [],
            courseId: row['course_id'] as String?,
            rememberedDays: daysByDeck[row['id']] ?? const {},
          ),
      ];
    });
  }

  StudyFlashcard _readCard(Map<String, Object?> row) {
    final rating = row['last_rating'] as String?;
    return StudyFlashcard(
      id: row['id'] as String,
      content: FlashcardContent(
        front: row['front_text'] as String,
        back: row['back_text'] as String,
        tags: (jsonDecode(row['tags'] as String) as List).cast<String>(),
        difficulty: FlashcardDifficulty.values.byName(
          row['difficulty'] as String,
        ),
      ),
      nextReview: DateTime.fromMillisecondsSinceEpoch(
        row['next_review_at'] as int,
      ),
      lastRating: rating == null ? null : RecallRating.values.byName(rating),
    );
  }

  @override
  Future<void> remove(String userId, String deckId, {String? cardId}) async {
    final db = await _database.database;
    await db.transaction((tx) async {
      await tx.delete(
        _cards,
        where: 'user_id=? AND deck_id=?${cardId == null ? "" : " AND id=?"}',
        whereArgs: [userId, deckId, ?cardId],
      );
      if (cardId == null) {
        await tx.delete(
          _decks,
          where: 'user_id=? AND id=?',
          whereArgs: [userId, deckId],
        );
      }
    });
  }

  @override
  Future<void> createDeck(
    String userId,
    String title, {
    String? courseId,
    String? deckId,
  }) async {
    final name = FlashcardDeck.validateTitle(title);
    final db = await _database.database;
    if (courseId != null &&
        (await db.query(
          'courses_local',
          where: 'user_id=? AND id=?',
          whereArgs: [userId, courseId],
        )).isEmpty) {
      throw const FormatException('Môn học không tồn tại.');
    }
    if (deckId != null) {
      if (await db.update(
            _decks,
            {'title': name, 'course_id': courseId},
            where: 'user_id=? AND id=?',
            whereArgs: [userId, deckId],
          ) !=
          1) {
        throw StateError('Missing deck');
      }
      return;
    }
    await db.insert(_decks, {
      'course_id': courseId,
      'user_id': userId,
      'id': const Uuid().v4(),
      'title': name,
    });
  }

  @override
  Future<void> saveCard(
    String userId,
    String deckId,
    FlashcardContent content, {
    String? cardId,
  }) async {
    final db = await _database.database;
    final values = {
      'front_text': content.front,
      'back_text': content.back,
      'tags': jsonEncode(content.tags),
      'difficulty': content.difficulty.name,
    };
    if (cardId != null) {
      final count = await db.update(
        _cards,
        values,
        where: 'user_id = ? AND deck_id = ? AND id = ?',
        whereArgs: [userId, deckId, cardId],
      );
      if (count != 1) throw StateError('Flashcard missing');
      return;
    }
    await db.transaction<void>((txn) async {
      final deck = await txn.query(
        _decks,
        columns: ['id'],
        where: 'user_id = ? AND id = ?',
        whereArgs: [userId, deckId],
      );
      if (deck.isEmpty) throw StateError('Deck missing');
      await txn.insert(_cards, {
        ...values,
        'user_id': userId,
        'deck_id': deckId,
        'id': const Uuid().v4(),
        'next_review_at': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  @override
  Future<void> rate(
    String userId,
    String deckId,
    String cardId,
    RecallRating rating,
    DateTime now,
  ) async {
    final db = await _database.database;
    await db.transaction<void>((txn) async {
      final count = await txn.update(
        _cards,
        {
          'last_rating': rating.name,
          'next_review_at': rating.nextReview(now).millisecondsSinceEpoch,
        },
        where: 'user_id = ? AND deck_id = ? AND id = ? AND next_review_at <= ?',
        whereArgs: [userId, deckId, cardId, now.millisecondsSinceEpoch],
      );
      if (count != 1) throw StateError('Flashcard is unavailable for review');
      if (rating == RecallRating.remembered) {
        await txn.insert(_days, {
          'user_id': userId,
          'deck_id': deckId,
          'study_day': FlashcardDeck.dayKey(now),
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }
}
