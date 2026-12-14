import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/exam.dart';
import '../../domain/repositories/exam_repository.dart';

class ExamRepositoryImpl implements ExamRepository {
  ExamRepositoryImpl(this._appDatabase);

  static const _examScope = '''
    FROM exams_local AS exam
    JOIN courses_local AS course ON course.id = exam.course_id
    WHERE course.user_id = ? AND course.semester_id = ?
  ''';
  final AppDatabase _appDatabase;

  @override
  Future<List<Exam>> list({
    required String userId,
    required String semesterId,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT exam.id, exam.course_id, course.name AS course_name, exam.starts_at
      $_examScope
      ORDER BY exam.starts_at, exam.id
    ''',
      [userId, semesterId],
    );
    return rows.map(_readExam).toList();
  }

  @override
  Future<ExamProfile?> getById({
    required String userId,
    required String semesterId,
    required String examId,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT exam.*, course.name AS course_name
      $_examScope
      AND exam.id = ?
    ''',
      [userId, semesterId, examId],
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    return (
      exam: _readExam(row),
      details: ExamDetails(
        type: row['exam_type'] as String?,
        room: row['room'] as String?,
        seatNumber: row['seat_number'] as String?,
        durationMinutes: row['duration_minutes'] as int?,
        weightPercent: row['weight_percent'] as int?,
        format: row['exam_format'] as String?,
        topics: row['topics'] as String?,
        checklist: _decodeChecklist(row['checklist'] as String?),
      ),
    );
  }

  Exam _readExam(Map<String, Object?> row) => Exam(
    id: row['id'] as String,
    courseId: row['course_id'] as String?,
    courseName: row['course_name'] as String,
    startsAt: DateTime.parse(row['starts_at'] as String),
  );

  @override
  Future<void> create({
    required String userId,
    required String semesterId,
    required String courseId,
    required DateTime startsAt,
    required ExamDetails details,
  }) async {
    final db = await _appDatabase.database;
    await db.transaction<void>((txn) async {
      final courses = await txn.query(
        'courses_local',
        columns: ['id'],
        where: 'id = ? AND user_id = ? AND semester_id = ?',
        whereArgs: [courseId, userId, semesterId],
        limit: 1,
      );
      if (courses.isEmpty) throw StateError('Không tìm thấy môn thi.');
      await txn.insert('exams_local', {
        'id': const Uuid().v4(),
        'course_id': courseId,
        'starts_at': startsAt.toIso8601String(),
        'exam_type': details.type,
        'room': details.room,
        'seat_number': details.seatNumber,
        'duration_minutes': details.durationMinutes,
        'weight_percent': details.weightPercent,
        'exam_format': details.format,
        'topics': details.topics,
        'checklist': _encodeChecklist(details.checklist),
      });
    });
  }

  @override
  Future<void> addChecklistItem({
    required String userId,
    required String semesterId,
    required String examId,
    required String title,
  }) => _updateChecklist(userId, semesterId, examId, (items) {
    items.add(ExamChecklistItem(title: title));
  });

  @override
  Future<void> setChecklistItemCompleted({
    required String userId,
    required String semesterId,
    required String examId,
    required int index,
    required bool completed,
  }) => _updateChecklist(userId, semesterId, examId, (items) {
    final item = items[index];
    items[index] = ExamChecklistItem(title: item.title, completed: completed);
  });

  Future<void> _updateChecklist(
    String userId,
    String semesterId,
    String examId,
    void Function(List<ExamChecklistItem>) update,
  ) async {
    final db = await _appDatabase.database;
    await db.transaction<void>((txn) async {
      final rows = await txn.rawQuery(
        '''
        SELECT exam.checklist
        $_examScope
        AND exam.id = ?
      ''',
        [userId, semesterId, examId],
      );
      if (rows.isEmpty) throw StateError('Không tìm thấy buổi thi.');
      final items = _decodeChecklist(rows.single['checklist'] as String?);
      update(items);
      await txn.update(
        'exams_local',
        {'checklist': _encodeChecklist(items)},
        where: 'id = ?',
        whereArgs: [examId],
      );
    });
  }

  static String _encodeChecklist(List<ExamChecklistItem> items) => jsonEncode({
    'items': [
      for (final item in items)
        {'title': item.title, 'completed': item.completed},
    ],
  });

  static List<ExamChecklistItem> _decodeChecklist(String? text) {
    if (text == null || text.trim().isEmpty) return [];
    try {
      if (jsonDecode(text) case {'items': final List<dynamic> items}) {
        return [
          for (final item in items)
            if (item case {
              'title': final String title,
              'completed': final bool completed,
            })
              ExamChecklistItem(title: title, completed: completed),
        ];
      }
    } on FormatException {
      // Existing exams can contain plain text entered in the creation form.
    }
    return ExamChecklistItem.fromLines(text);
  }
}
