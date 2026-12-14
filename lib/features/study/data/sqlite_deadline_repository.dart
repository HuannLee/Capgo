import 'package:uuid/uuid.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/failures.dart';
import '../domain/study_deadline.dart';
import 'deadline_file_store.dart';

class SqliteDeadlineRepository implements DeadlineRepository {
  SqliteDeadlineRepository(this._appDatabase, this._files);

  static const _table = 'deadlines_local';
  static const _owner = 'user_id = ? AND id = ?';
  final AppDatabase _appDatabase;
  final DeadlineFileStore _files;

  @override
  Future<Either<Failure, List<StudyDeadline>>> list(String userId) async {
    try {
      final db = await _appDatabase.database;
      final rows = await db.query(
        _table,
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      return right(rows.map(_fromRow).toList());
    } on Exception {
      return left(const CacheFailure('Không thể tải danh sách deadline.'));
    }
  }

  @override
  Future<Either<Failure, StudyDeadline>> find(
    String userId,
    String deadlineId,
  ) async {
    try {
      final db = await _appDatabase.database;
      final rows = await db.query(
        _table,
        where: _owner,
        whereArgs: [userId, deadlineId],
      );
      if (rows.isEmpty) {
        return left(const CacheFailure('Không tìm thấy bài tập.'));
      }
      return right(_fromRow(rows.single));
    } on Exception {
      return left(const CacheFailure('Không thể tải bài tập.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> submit(
    String userId,
    String deadlineId,
    SubmissionFile file,
  ) async {
    String? savedPath;
    try {
      final db = await _appDatabase.database;
      savedPath = await _files.copy(file);
      final now = DateTime.now().toUtc().toIso8601String();
      final updated = await db.update(
        _table,
        {
          'status': 'submitted',
          'submission_file_name': file.name,
          'submission_file_path': savedPath,
          'submitted_at': now,
          'updated_at': now,
        },
        where:
            "$_owner AND status <> 'submitted' AND origin <> 'personal' AND submission_file_path IS NULL",
        whereArgs: [userId, deadlineId],
      );
      if (updated == 1) return right(unit);
    } on Exception {
      // The copy is provisional until SQLite accepts the submission.
    }
    if (savedPath != null) await _files.discard(savedPath);
    return left(const CacheFailure('Không thể lưu bài nộp. Vui lòng thử lại.'));
  }

  static const _personal = "$_owner AND origin='personal'";
  @override
  Future<String> savePersonal(
    String user, {
    String? id,
    required String title,
    required String courseId,
    required String description,
    required DateTime due,
    SubmissionFile? attachment,
  }) async {
    if (title.trim().isEmpty || user.isEmpty) throw const FormatException();
    final db = await _appDatabase.database;
    final path = attachment == null ? null : await _files.copy(attachment);
    final key = id ?? const Uuid().v4();
    try {
      await db.transaction((txn) async {
        final course = (await txn.query(
          'courses_local',
          columns: ['name'],
          where: 'id=? AND user_id=?',
          whereArgs: [courseId, user],
        )).single;
        final data = {
          'title': title.trim(),
          'description': description.trim(),
          'course_id': courseId,
          'course_name': course['name'],
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'due_at': due.toUtc().toIso8601String(),
          'instructor_file_path': ?path,
        };
        if (id == null) {
          await txn.insert(_table, {
            ...data,
            'user_id': user,
            'id': key,
            'status': 'todo',
            'origin': 'personal',
          });
        } else if (await txn.update(
              _table,
              data,
              where: _personal,
              whereArgs: [user, key],
            ) !=
            1) {
          throw StateError('Missing personal deadline');
        }
      });
      return key;
    } catch (_) {
      if (path != null) await _files.discard(path);
      rethrow;
    }
  }

  @override
  Future<void> changePersonal(
    String user,
    String id,
    PersonalAction action,
  ) async {
    final db = await _appDatabase.database;
    final args = [user, id];
    final now = DateTime.now().toUtc().toIso8601String();
    final count = switch (action) {
      PersonalAction.delete => await db.delete(
        _table,
        where: _personal,
        whereArgs: args,
      ),
      PersonalAction.complete => await db.update(
        _table,
        {'status': 'submitted', 'submitted_at': now, 'updated_at': now},
        where: "$_personal AND status!='submitted'",
        whereArgs: args,
      ),
      PersonalAction.start || PersonalAction.reopen => await db.update(
        _table,
        {'status': 'in_progress', 'submitted_at': null, 'updated_at': now},
        where: "$_personal AND status=?",
        whereArgs: [
          ...args,
          action == PersonalAction.start ? 'todo' : 'submitted',
        ],
      ),
    };
    if (count != 1) throw StateError('Invalid personal deadline action');
  }

  StudyDeadline _fromRow(Map<String, Object?> row) => StudyDeadline(
    personal: row['origin'] == 'personal',
    confirmed:
        row['origin'] == 'server' &&
        row['status'] == 'submitted' &&
        row['submission_file_path'] == null,
    completedAt: DateTime.tryParse(
      row['submitted_at'] as String? ?? '',
    )?.toLocal(),
    id: row['id'] as String,
    title: row['title'] as String,
    courseName: row['course_name'] as String,
    courseId: row['course_id'] as String?,
    description: row['description'] as String?,
    dueAt: DateTime.parse(row['due_at'] as String).toLocal(),
    status: DeadlineStatus.fromStorage(row['status'] as String),
    instructorFileUrl: row['instructor_file_url'] as String?,
    instructorFilePath: row['instructor_file_path'] as String?,
    submissionName: row['submission_file_name'] as String?,
    submissionPath: row['submission_file_path'] as String?,
    submissionUrl: row['submission_file_url'] as String?,
  );
}
