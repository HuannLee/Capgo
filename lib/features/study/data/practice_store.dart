import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/app_database.dart';
import '../domain/quiz.dart';

class PracticeStore {
  PracticeStore(this.app);
  final AppDatabase app;
  Future<Map<String, String>> courses(String user) async {
    final rows = await (await app.database).query(
      'courses_local',
      columns: ['id', 'code', 'name'],
      where: 'user_id=?',
      whereArgs: [user],
      orderBy: 'name',
    );
    return {
      for (final r in rows) r['id'] as String: '${r['code']} · ${r['name']}',
    };
  }

  Future<List<Map<String, dynamic>>> _rows(String table, String user) async {
    final rows = await (await app.database).query(
      table,
      where: 'user_id=?',
      whereArgs: [user],
      orderBy: 'updated_at DESC',
    );
    return [
      for (final r in rows)
        jsonDecode(r['payload'] as String) as Map<String, dynamic>,
    ];
  }

  Future<List<QuizSet>> sets(String user) async =>
      (await _rows('quiz_sets_local', user)).map(QuizSet.decode).toList();
  Future<void> save(String user, QuizSet set) async {
    set.validate();
    if (set.courseId != null &&
        !(await courses(user)).containsKey(set.courseId)) {
      throw const FormatException('Môn học không tồn tại.');
    }
    await (await app.database).insert('quiz_sets_local', {
      'user_id': user,
      'id': set.id,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
      'payload': jsonEncode(set.toMap()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> remove(String user, String id) async {
    await (await app.database).delete(
      'quiz_sets_local',
      where: 'user_id=? AND id=?',
      whereArgs: [user, id],
    );
  }

  Future<void> record(String user, QuizRecord r) async {
    await (await app.database).insert('quiz_results_local', {
      'user_id': user,
      'id': r.id,
      'updated_at': r.date.millisecondsSinceEpoch,
      'payload': jsonEncode({
        'id': r.id,
        'date': r.date.toIso8601String(),
        'ms': r.elapsed.inMilliseconds,
        'set': r.set.toMap(),
        'answers': r.result.answers,
        'correct': r.result.correct,
      }),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<QuizRecord>> history(String user) async => [
    for (final r in await _rows('quiz_results_local', user))
      QuizRecord(
        r['id'] as String,
        QuizSet.decode(r['set'] as Map<String, dynamic>),
        (
          correct: r['correct'] as int,
          answers: (r['answers'] as List).cast<int?>(),
        ),
        DateTime.parse(r['date'] as String).toLocal(),
        Duration(milliseconds: r['ms'] as int),
      ),
  ];
}
