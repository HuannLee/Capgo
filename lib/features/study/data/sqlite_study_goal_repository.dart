import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/repositories/study_goal_repository.dart';

class SqliteStudyGoalRepository implements StudyGoalRepository {
  SqliteStudyGoalRepository(this._database);
  final AppDatabase _database;

  @override
  Future<List<String>> goals(String userId) async {
    final db = await _database.database;
    final rows = await db.query(
      'study_goals_local',
      columns: ['title'],
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC, id',
    );
    return [for (final row in rows) row['title'] as String];
  }

  @override
  Future<void> addGoal(String userId, String title) async {
    final name = title.trim();
    if (name.isEmpty) throw const FormatException('Nhập tên mục tiêu tự học.');
    final db = await _database.database;
    await db.insert('study_goals_local', {
      'user_id': userId,
      'id': const Uuid().v4(),
      'title': name,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }
}
