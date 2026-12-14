import '../../domain/grades.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/course_session_conflicts.dart';
import '../../domain/entities/course.dart';
import '../../domain/repositories/course_repository.dart';
import '../sqlite_grade_store.dart';

class CourseRepositoryImpl implements CourseRepository {
  CourseRepositoryImpl(this._appDatabase);

  static const _table = 'courses_local';
  final AppDatabase _appDatabase;

  @override
  Future<List<Course>> list({
    required String userId,
    required String semesterId,
  }) async => _list(
    await _appDatabase.database,
    userId,
    semesterId,
    await SqliteGradeStore(_appDatabase).scale(userId),
  );

  Future<List<Course>> _list(
    DatabaseExecutor db,
    String userId,
    String semesterId, [
    GradeScale scale = const GradeScale(),
  ]) async {
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND semester_id = ?',
      whereArgs: [userId, semesterId],
      orderBy: 'code COLLATE NOCASE',
    );
    return rows
        .map(
          (row) => Course(
            scale: scale,
            id: row['id'] as String,
            code: row['code'] as String,
            name: row['name'] as String,
            credits: row['credits'] as int,
            finalScore10: (row['final_score_10'] as num?)?.toDouble(),
            gpa4: (row['gpa_4'] as num?)?.toDouble(),
            letterGrade: row['letter_grade'] as String?,
            grades: SqliteGradeStore.decode(row['grade_components'] as String?),
            session: row['class_code'] == null
                ? null
                : CourseSession(
                    classCode: row['class_code'] as String,
                    weekday: row['class_weekday'] as int,
                    startMinute: row['class_start_minute'] as int,
                    endMinute: row['class_end_minute'] as int,
                    room: row['class_room'] as String?,
                  ),
          ),
        )
        .toList();
  }

  @override
  Future<void> create({
    required String userId,
    required String semesterId,
    required String code,
    required String name,
    required int credits,
  }) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      final semester = await txn.query(
        'semesters_local',
        columns: ['id'],
        where: 'id = ? AND user_id = ?',
        whereArgs: [semesterId, userId],
        limit: 1,
      );
      if (semester.isEmpty) throw StateError('Không tìm thấy học kỳ.');

      final duplicate = await txn.query(
        _table,
        columns: ['id'],
        where: 'user_id = ? AND semester_id = ? AND code = ? COLLATE NOCASE',
        whereArgs: [userId, semesterId, code],
        limit: 1,
      );
      if (duplicate.isNotEmpty) throw const DuplicateCourseCode();

      await txn.insert(_table, {
        'id': const Uuid().v4(),
        'user_id': userId,
        'semester_id': semesterId,
        'code': code,
        'name': name,
        'credits': credits,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    });
  }

  @override
  Future<void> saveSession({
    required String userId,
    required String semesterId,
    required String courseId,
    required CourseSession session,
  }) async {
    final db = await _appDatabase.database;
    await db.transaction<void>((txn) async {
      final courses = await _list(txn, userId, semesterId);
      checkCourseSessionConflicts(
        courseId: courseId,
        session: session,
        semesterCourses: courses,
      );
      final updated = await txn.update(
        _table,
        {
          'class_code': session.classCode,
          'class_weekday': session.weekday,
          'class_start_minute': session.startMinute,
          'class_end_minute': session.endMinute,
          'class_room': session.room,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'id = ? AND user_id = ? AND semester_id = ?',
        whereArgs: [courseId, userId, semesterId],
      );
      if (updated == 0) throw StateError('Không tìm thấy môn học.');
    });
  }
}
