import '../../../core/database/app_database.dart';
import '../domain/exam_review_plan.dart';
import '../domain/schedule_event.dart';

class ReviewCalendar {
  ReviewCalendar(this.database);
  final AppDatabase database;
  Future<BusyCalendar> load(
    String owner,
    String semester,
    List<ScheduleEvent> events,
  ) async {
    final db = await database.database;
    final classes = await db.rawQuery(
      '''SELECT class_weekday,class_start_minute,class_end_minute FROM courses_local c JOIN semesters_local s ON c.semester_id=s.id AND c.user_id=s.user_id WHERE c.user_id=? AND (s.id=? OR s.is_current=1) AND class_weekday IS NOT NULL AND class_start_minute IS NOT NULL AND class_end_minute IS NOT NULL''',
      [owner, semester],
    );
    final exams = await db.rawQuery(
      'SELECT starts_at,duration_minutes FROM exams_local e JOIN courses_local c ON e.course_id=c.id WHERE c.user_id=?',
      [owner],
    );
    final periods = <BusyPeriod>[];
    for (final row in exams) {
      final start = DateTime.parse(row['starts_at'] as String).toLocal();
      final length = row['duration_minutes'] as int?;
      // No known end: reserve the rest of the exam day.
      periods.add((
        start: start,
        end: length == null || length <= 0
            ? DateTime(start.year, start.month, start.day + 1)
            : start.add(Duration(minutes: length)),
      ));
    }
    return (day) {
      DateTime at(Object? m) =>
          DateTime(day.year, day.month, day.day, 0, m as int);
      return [
        ...periods,
        for (final row in classes)
          if (row['class_weekday'] == day.weekday)
            (
              start: at(row['class_start_minute']),
              end: at(row['class_end_minute']),
            ),
        for (final e in events)
          for (final o in e.occurrencesOn(day))
            if (o.end != null) (start: o.start, end: o.end!),
      ];
    };
  }
}
