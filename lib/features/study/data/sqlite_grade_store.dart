import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../domain/grades.dart';

class SqliteGradeStore {
  SqliteGradeStore(this._database);

  final AppDatabase _database;
  static const _targets = 'gpa_targets_local';

  static CourseGrades? decode(String? json) {
    if (json == null) return null;
    final data = jsonDecode(json) as Map<String, dynamic>;
    return CourseGrades({
      for (final component in GradeComponent.values)
        component: (
          score: (data[component.name]['score'] as num?)?.toDouble(),
          weight: (data[component.name]['weight'] as num).toDouble(),
        ),
    });
  }

  Future<void> save({
    required String userId,
    required String semesterId,
    required String courseId,
    required CourseGrades grades,
  }) async {
    final db = await _database.database;
    final count = await db.update(
      'courses_local',
      {
        'grade_components': jsonEncode({
          for (final entry in grades.entries.entries)
            entry.key.name: {
              'score': entry.value.score,
              'weight': entry.value.weight,
            },
        }),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where:
          'id = ? AND user_id = ? AND semester_id = ? AND EXISTS ('
          'SELECT 1 FROM semesters_local WHERE id = courses_local.semester_id '
          'AND user_id = courses_local.user_id)',
      whereArgs: [courseId, userId, semesterId],
    );
    if (count != 1) throw StateError('Không tìm thấy môn học.');
  }

  Future<double> loadTarget(String userId) async {
    final db = await _database.database;
    final rows = await db.query(
      _targets,
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    return rows.isEmpty ? 3.30 : (rows.single['target'] as num).toDouble();
  }

  Future<void> saveTarget(String userId, double target) async {
    validateGpaTarget(target);
    final db = await _database.database;
    await db.insert(_targets, {
      'user_id': userId,
      'target': target,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
