import 'dart:developer' as developer;

import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/database/app_database.dart';

/// Imports the signed-in user's study metadata into the existing offline cache.
Future<void> cacheSupabaseStudyCatalogue(
  AppDatabase database,
  SupabaseClient client,
  String userId,
) async {
  if (client.auth.currentUser?.id != userId) return;
  try {
    final result = await Future.wait([
      client
          .from('semesters')
          .select('id, user_id, name, academic_year, is_current, updated_at')
          .eq('user_id', userId),
      client
          .from('courses')
          .select(
            'id, user_id, semester_id, code, name, credits, completion_percent, syllabus_info, meet_url, updated_at',
          )
          .eq('user_id', userId),
      client
          .from('deadlines')
          .select(
            'id, user_id, course_id, course_name, title, description, due_at, status, '
            'instructor_file_url, submission_file_name, submission_file_url, submitted_at, updated_at',
          )
          .eq('user_id', userId),
      client
          .from('documents')
          .select(
            'id, user_id, course_id, title, doc_type, content_text, file_url, tags, updated_at',
          )
          .eq('user_id', userId)
          .not('course_id', 'is', null),
    ]).timeout(const Duration(seconds: 5));
    if (client.auth.currentUser?.id != userId) return;
    final [semesters, courses, deadlines, documents] = result;
    final db = await database.database;
    await db.transaction((txn) async {
      final current = await txn.query(
        'semesters_local',
        where: 'user_id=? AND is_current=1',
        whereArgs: [userId],
      );
      final selected = semesters.where((s) => s['is_current'] == true);
      for (final semester in semesters) {
        await _cacheRow(txn, 'semesters_local', {
          ...semester,
          if (current.isNotEmpty)
            'is_current': current.single['id'] == semester['id'] ? 1 : 0
          else
            'is_current': selected.length == 1 && semester['is_current'] == true
                ? 1
                : 0,
        });
      }
      await txn.rawUpdate(
        'UPDATE semesters_local SET is_current=1 WHERE user_id=? AND (SELECT COUNT(*) FROM semesters_local WHERE user_id=?)=1',
        [userId, userId],
      );
      for (final course in courses) {
        await _cacheRow(txn, 'courses_local', course);
      }
      for (final deadline in deadlines) {
        final pending = await txn.query(
          'deadlines_local',
          columns: ['origin', 'submission_file_path'],
          where: 'id = ? AND user_id = ?',
          whereArgs: [deadline['id'], userId],
        );
        if (pending.firstOrNull?['origin'] == 'personal') continue;
        final data = {...deadline, 'origin': 'server'};
        if (pending.firstOrNull?['submission_file_path'] != null) {
          // A read from the server cannot acknowledge or replace our local file.
          data.remove('status');
          data.remove('submission_file_name');
          data.remove('submission_file_url');
          data.remove('submitted_at');
          data.remove('updated_at');
        }
        await _cacheRow(txn, 'deadlines_local', data, insert: pending.isEmpty);
      }
      for (final document in documents) {
        final tags = (document['tags'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .map((tag) => tag.trim().toLowerCase());
        final kind = tags.contains('slide')
            ? 'slide'
            : tags.contains('reference')
            ? 'reference'
            : null;
        if (kind != null) {
          final data = {...document}..remove('tags');
          await _cacheRow(txn, 'documents_local', {
            ...data,
            'resource_kind': kind,
          });
        }
      }
    });
  } on Exception catch (error, stack) {
    developer.log(
      'Không thể cập nhật dữ liệu học tập.',
      error: error,
      stackTrace: stack,
    );
  }
}

Future<void> _cacheRow(
  Transaction db,
  String table,
  Map<String, Object?> row, {
  bool insert = true,
}) async {
  if (insert) {
    await db.insert(table, row, conflictAlgorithm: ConflictAlgorithm.ignore);
  }
  await db.update(
    table,
    row,
    where: 'id = ? AND user_id = ?',
    whereArgs: [row['id'], row['user_id']],
  );
}
