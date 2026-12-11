import 'package:sqflite/sqflite.dart';

Future<void> ensureDeadlineSchema(Database db) async {
  // Match the semester table used by TV2-02 if that feature is present.
  await db.execute('''
    CREATE TABLE IF NOT EXISTS semesters_local (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      name TEXT NOT NULL,
      academic_year TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');
  const columns = {
    'semesters_local': {'is_current': 'INTEGER NOT NULL DEFAULT 0'},
    'courses_local': {
      'semester_id': 'TEXT',
      'completion_percent': 'INTEGER',
      'syllabus_info': 'TEXT',
      'meet_url': 'TEXT',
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
}
