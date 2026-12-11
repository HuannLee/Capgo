import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../domain/entities/exam.dart';
import '../domain/exam_review_plan.dart';
import '../domain/pomodoro.dart';
import '../domain/repositories/self_study_repository.dart';

class SqliteSelfStudyRepository implements SelfStudyRepository {
  SqliteSelfStudyRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<void> saveSession(String userId, FocusSession session) async {
    final db = await _appDatabase.database;
    await db.insert('study_sessions_local', {
      'id': session.id,
      'user_id': userId,
      'intervals': jsonEncode([
        for (final interval in session.intervals)
          [
            interval.start.toUtc().toIso8601String(),
            interval.end.toUtc().toIso8601String(),
          ],
      ]),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  @override
  Future<List<FocusSession>> sessions(String userId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'study_sessions_local',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    return [
      for (final row in rows)
        FocusSession(row['id'] as String, [
          for (final interval in jsonDecode(row['intervals'] as String) as List)
            (
              start: DateTime.parse(interval[0] as String),
              end: DateTime.parse(interval[1] as String),
            ),
        ]),
    ];
  }

  @override
  Future<void> savePlan(String userId, ExamReviewPlan plan) async {
    final db = await _appDatabase.database;
    await db.insert('exam_review_plans_local', {
      'user_id': userId,
      'exam_id': plan.exam.id,
      'course_name': plan.exam.courseName,
      'starts_at': plan.exam.startsAt.toIso8601String(),
      'minutes_per_day': plan.minutesPerDay,
      'weekdays': jsonEncode(plan.weekdays.toList()),
      'days': jsonEncode([
        for (final (index, day) in plan.days.indexed)
          {
            'date': day.day.toIso8601String(),
            'topics': day.topics,
            if (index == 0 && plan.startDate != null)
              'start_date': plan.startDate!.toIso8601String(),
          },
      ]),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<ExamReviewPlan>> plans(String userId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'exam_review_plans_local',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'starts_at, exam_id',
    );
    return rows.map(_readPlan).toList();
  }

  ExamReviewPlan _readPlan(Map<String, Object?> row) {
    final days = (jsonDecode(row['days'] as String) as List)
        .cast<Map<String, dynamic>>();
    final first = days.firstOrNull;
    final start = first?['start_date'] as String? ?? first?['date'] as String?;
    return ExamReviewPlan(
      exam: Exam(
        id: row['exam_id'] as String,
        courseName: row['course_name'] as String,
        startsAt: DateTime.parse(row['starts_at'] as String),
      ),
      minutesPerDay: row['minutes_per_day'] as int,
      weekdays: (jsonDecode(row['weekdays'] as String) as List)
          .cast<int>()
          .toSet(),
      startDate: start == null ? null : DateTime.parse(start),
      days: [
        for (final day in days)
          (
            day: DateTime.parse(day['date'] as String),
            topics: (day['topics'] as List).cast<String>(),
          ),
      ],
    );
  }
}
