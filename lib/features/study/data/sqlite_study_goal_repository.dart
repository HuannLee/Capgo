import 'package:uuid/uuid.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/app_database.dart';
import '../domain/repositories/study_goal_repository.dart';

class SqliteStudyGoalRepository implements StudyGoalRepository {
  SqliteStudyGoalRepository(this._database);
  final AppDatabase _database;
  @override
  Future<StudyBoard> goals(String userId) async {
    final db = await _database.database;
    Future<List<Map<String, Object?>>> read(String table) =>
        db.query(table, where: 'user_id=?', whereArgs: [userId]);
    final rows = await read('study_goals_local');
    return StudyBoard(
      goals: [
        for (final row in rows)
          StudyTask(
            'g:${row['id']}',
            row['title'] as String,
            row['due_at'] == null
                ? DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int)
                : DateTime.parse(row['due_at'] as String).toLocal(),
            done: row['completed'] == 1,
          ),
      ],
      pins: {
        for (final r in await read('study_pins_local')) r['task_id'] as String,
      },
      target:
          (await read('focus_targets_local')).firstOrNull?['minutes'] as int?,
    );
  }

  @override
  Future<void> addGoal(
    String userId,
    String title, {
    String? id,
    DateTime? due,
  }) async {
    if (title.trim().isEmpty) throw const FormatException('Nhập tên mục tiêu.');
    final db = await _database.database;
    final now = DateTime.now();
    final data = {
      'title': title.trim(),
      'due_at': (due ?? DateTime(now.year, now.month, now.day, 23, 59))
          .toUtc()
          .toIso8601String(),
    };
    if (id == null) {
      await db.insert('study_goals_local', {
        ...data,
        'user_id': userId,
        'id': const Uuid().v4(),
        'created_at': now.millisecondsSinceEpoch,
      });
    } else {
      await _update(userId, id, data);
    }
  }

  Future<void> _update(
    String user,
    String id,
    Map<String, Object?> data,
  ) async {
    if (await (await _database.database).update(
          'study_goals_local',
          data,
          where: 'user_id=? AND id=?',
          whereArgs: [user, id],
        ) !=
        1) {
      throw StateError('Missing goal');
    }
  }

  @override
  Future<void> complete(String user, String id, bool value) =>
      _update(user, id, {'completed': value ? 1 : 0});
  @override
  Future<void> remove(String user, String id) async {
    await (await _database.database).transaction((t) async {
      await t.delete(
        'study_goals_local',
        where: 'user_id=? AND id=?',
        whereArgs: [user, id],
      );
      await t.delete(
        'study_pins_local',
        where: 'user_id=? AND task_id=?',
        whereArgs: [user, 'g:$id'],
      );
    });
  }

  @override
  Future<void> pin(String user, String key, bool value) async {
    final db = await _database.database;
    if (value) {
      await db.insert('study_pins_local', {
        'user_id': user,
        'task_id': key,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await db.delete(
        'study_pins_local',
        where: 'user_id=? AND task_id=?',
        whereArgs: [user, key],
      );
    }
  }

  @override
  Future<void> target(String user, int minutes) async {
    if (minutes <= 0 || minutes > 10080) {
      throw const FormatException('Nhập từ 1 đến 10080 phút.');
    }
    await (await _database.database).insert('focus_targets_local', {
      'user_id': user,
      'minutes': minutes,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
