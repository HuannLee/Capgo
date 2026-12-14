import '../domain/entities/course.dart';
import '../../../core/database/app_database.dart';
import '../domain/study_course.dart';

class SqliteStudyCourseRepository {
  SqliteStudyCourseRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<void> saveMeet(String user, String id, String? url) async {
    if (await (await _appDatabase.database).update(
          'courses_local',
          {'personal_meet_url': url},
          where: 'user_id=? AND id=?',
          whereArgs: [user, id],
        ) !=
        1) {
      throw StateError('Missing course');
    }
  }

  Future<List<StudyCourse>> listCurrent(String userId) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final courses = await txn.rawQuery(
        '''
        SELECT s.name AS term,s.academic_year,c.class_code,c.class_weekday,c.class_start_minute,c.class_end_minute,c.class_room,c.id, c.name,c.code,c.credits,c.personal_meet_url, c.completion_percent, c.syllabus_info, c.meet_url
        FROM courses_local c
        JOIN semesters_local s ON s.id = c.semester_id AND s.user_id = c.user_id
        WHERE c.user_id = ? AND s.is_current = 1
        ORDER BY c.name COLLATE NOCASE, c.id
      ''',
        [userId],
      );
      if (courses.isEmpty) return const <StudyCourse>[];
      final documents = await txn.query(
        'documents_local',
        columns: [
          'id',
          'remote_owner',
          'course_id',
          'title',
          'content_text',
          'file_url',
          'resource_kind',
        ],
        where:
            "user_id = ? AND resource_kind IN ('slide', 'reference','local_syllabus','local_slide','local_reference')",
        whereArgs: [userId],
        orderBy: 'title COLLATE NOCASE',
      );
      final resourcesByCourse = <String, List<StudyCourseResource>>{};
      for (final document in documents) {
        final courseId = document['course_id'] as String?;
        if (courseId == null) continue;
        (resourcesByCourse[courseId] ??= []).add(
          StudyCourseResource(
            id: document['id'] as String?,
            personal:
                document['remote_owner'] == null &&
                (document['resource_kind'] as String).startsWith('local_'),
            kind: document['resource_kind'] == 'local_syllabus'
                ? CourseResourceKind.syllabus
                : (document['resource_kind'] as String).endsWith('slide')
                ? CourseResourceKind.slide
                : CourseResourceKind.reference,
            title: document['title'] as String,
            content: document['content_text'] as String?,
            url: document['file_url'] as String?,
          ),
        );
      }
      return courses.map((row) {
        final id = row['id'] as String;
        return StudyCourse(
          id: id,
          name: row['name'] as String,
          term: [
            row['term'],
            row['academic_year'],
          ].whereType<String>().join(' · '),
          session: row['class_code'] == null
              ? null
              : CourseSession(
                  classCode: row['class_code'] as String,
                  weekday: row['class_weekday'] as int,
                  startMinute: row['class_start_minute'] as int,
                  endMinute: row['class_end_minute'] as int,
                  room: row['class_room'] as String?,
                ),
          completionPercent: row['completion_percent'] as int?,
          syllabus: row['syllabus_info'] as String?,
          code: row['code'] as String? ?? '',
          credits: row['credits'] as int? ?? 0,
          meetUrl:
              row['personal_meet_url'] as String? ?? row['meet_url'] as String?,
          resources: resourcesByCourse[id] ?? const [],
        );
      }).toList();
    });
  }
}
