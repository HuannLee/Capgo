import 'package:sqflite/sqflite.dart';

Future<void> ensureDeadlineSchema(Database db) async {
  const columns = {
    'semesters_local': {'is_current': 'INTEGER NOT NULL DEFAULT 0'},
    'courses_local': {
      'completion_percent': 'INTEGER',
      'syllabus_info': 'TEXT',
      'meet_url': 'TEXT',
      'personal_meet_url': 'TEXT',
    },
    'deadlines_local': {
      'course_id': 'TEXT',
      'description': 'TEXT',
      'instructor_file_url': 'TEXT',
      'instructor_file_path': 'TEXT',
      'submission_file_name': 'TEXT',
      'submission_file_path': 'TEXT',
      'submission_file_url': 'TEXT',
      'submitted_at': 'TEXT',
      'origin': "TEXT NOT NULL DEFAULT 'unknown'",
    },
    'documents_local': {
      'course_id': 'TEXT',
      'file_url': 'TEXT',
      'resource_kind': 'TEXT',
    },
  };
  for (final entry in columns.entries) {
    final existing = await db.rawQuery('PRAGMA table_info(${entry.key})');
    final names = existing.map((row) => row['name']).toSet();
    for (final column in entry.value.entries) {
      if (!names.contains(column.key)) {
        await db.execute(
          'ALTER TABLE ${entry.key} ADD COLUMN ${column.key} ${column.value}',
        );
      }
    }
  }
  // Ambiguous legacy choices require an explicit selection.
  await db.execute(
    '''UPDATE semesters_local SET is_current=0 WHERE user_id IN
    (SELECT user_id FROM semesters_local WHERE is_current=1 GROUP BY user_id HAVING count(*)>1)''',
  );
  await db.execute(
    '''UPDATE semesters_local SET is_current=1 WHERE user_id IN
    (SELECT user_id FROM semesters_local GROUP BY user_id HAVING count(*)=1)''',
  );
  await db.execute(
    '''CREATE UNIQUE INDEX IF NOT EXISTS current_semester_per_user
    ON semesters_local(user_id) WHERE is_current=1''',
  );
}
