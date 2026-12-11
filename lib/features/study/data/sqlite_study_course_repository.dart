import '../../../core/database/app_database.dart';
import '../domain/study_course.dart';

class SqliteStudyCourseRepository {
  SqliteStudyCourseRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<StudyCourse>> listCurrent(String userId) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final courses = await txn.rawQuery(
        '''
        SELECT c.id, c.name, c.completion_percent, c.syllabus_info, c.meet_url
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
          'course_id',
          'title',
          'content_text',
          'file_url',
          'resource_kind',
        ],
        where: "user_id = ? AND resource_kind IN ('slide', 'reference')",
        whereArgs: [userId],
        orderBy: 'title COLLATE NOCASE',
      );
      final resourcesByCourse = <String, List<StudyCourseResource>>{};
      for (final document in documents) {
        final courseId = document['course_id'] as String?;
        if (courseId == null) continue;
        (resourcesByCourse[courseId] ??= []).add(
          StudyCourseResource(
            kind: document['resource_kind'] == 'slide'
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
          completionPercent: row['completion_percent'] as int?,
          syllabus: row['syllabus_info'] as String?,
          meetUrl: row['meet_url'] as String?,
          resources: resourcesByCourse[id] ?? const [],
        );
      }).toList();
    });
  }
}
