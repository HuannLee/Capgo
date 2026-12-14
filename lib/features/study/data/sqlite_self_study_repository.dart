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
      'course_id': session.courseId,
      'course_name': session.courseName,
      'task_id': session.taskId,
      'task_title': session.taskTitle,
      'completed': session.completed == null
          ? null
          : session.completed!
          ? 1
          : 0,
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
        FocusSession(
          row['id'] as String,
          [
            for (final interval
                in jsonDecode(row['intervals'] as String) as List)
              (
                start: DateTime.parse(interval[0] as String),
                end: DateTime.parse(interval[1] as String),
              ),
          ],
          courseId: row['course_id'] as String?,
          courseName: row['course_name'] as String?,
          taskId: row['task_id'] as String?,
          taskTitle: row['task_title'] as String?,
          completed: row['completed'] == null ? null : row['completed'] == 1,
        ),
    ];
  }

  @override
  Future<void> deletePlan(String userId, String examId) async {
    await (await _appDatabase.database).delete(
      'exam_review_plans_local',
      where: 'user_id=? AND exam_id=?',
      whereArgs: [userId, examId],
    );
  }

  Future<List<ReviewSlot>> sessionsOn(
    String user,
    DateTime day, {
    String? courseId,
    bool? completed,
  }) async => [
    for (final p in await plans(user))
      if (courseId == null || p.exam.courseId == courseId)
        for (final s in p.slots)
          if (studyDay(s.start) == studyDay(day) &&
              (completed == null || p.completed.contains(s.topic) == completed))
            s,
  ];

  @override
  Future<void> savePlan(String userId, ExamReviewPlan plan) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      final exam = await txn.rawQuery(
        'SELECT e.starts_at FROM exams_local e JOIN courses_local c ON c.id=e.course_id WHERE e.id=? AND c.user_id=?',
        [plan.exam.id, userId],
      );
      if (exam.isEmpty ||
          !DateTime.parse(
            exam.single['starts_at'] as String,
          ).isAtSameMomentAs(plan.exam.startsAt)) {
        throw const FormatException('Lịch thi đã thay đổi. Hãy tải lại.');
      }
      await txn.insert('exam_review_plans_local', {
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
              if (index == 0) ...{
                'course_id': plan.exam.courseId,
                'completed': plan.completed.toList(),
                'reopened': plan.reopened.toList(),
                'durations': plan.durations,
                'from': plan.windowStart,
                'to': plan.windowEnd,
                'slots': [
                  for (final s in plan.slots)
                    {
                      'topic': s.topic,
                      'start': s.start.toIso8601String(),
                      'minutes': s.minutes,
                    },
                ],
              },
              if (index == 0 && plan.startDate != null)
                'start_date': plan.startDate!.toIso8601String(),
            },
        ]),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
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
      reopened: ((first?['reopened'] as List?) ?? []).cast<String>().toSet(),
      completed: ((first?['completed'] as List?) ?? []).cast<String>().toSet(),
      durations: Map<String, int>.from(first?['durations'] as Map? ?? {}),
      windowStart: first?['from'] as int? ?? 420,
      windowEnd: first?['to'] as int? ?? 1320,
      slots: [
        for (final slot in first?['slots'] as List? ?? [])
          (
            topic: slot['topic'] as String,
            start: DateTime.parse(slot['start'] as String).toLocal(),
            minutes: slot['minutes'] as int,
          ),
      ],
      exam: Exam(
        courseId: first?['course_id'] as String?,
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
