import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/semester.dart';
import '../../domain/repositories/semester_repository.dart';

class SemesterRepositoryImpl implements SemesterRepository {
  static const _table = 'semesters_local';
  final AppDatabase _appDatabase;

  SemesterRepositoryImpl(this._appDatabase);

  @override
  Future<List<Semester>> list(String userId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC, id',
    );
    return rows
        .map(
          (row) => Semester(
            isCurrent: row['is_current'] == 1,
            id: row['id'] as String,
            name: row['name'] as String,
            academicYear: row['academic_year'] as String,
          ),
        )
        .toList();
  }

  @override
  Future<void> create({
    required String userId,
    required String name,
    required String academicYear,
  }) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      final existing = await txn.query(
        _table,
        columns: ['id'],
        where: 'user_id=?',
        whereArgs: [userId],
        limit: 1,
      );
      await txn.insert(_table, {
        'is_current': existing.isEmpty ? 1 : 0,
        'id': const Uuid().v4(),
        'user_id': userId,
        'name': name,
        'academic_year': academicYear,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    });
  }

  @override
  Future<void> setCurrent(String userId, String id) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.update(
        _table,
        {'is_current': 0},
        where: 'user_id=? AND is_current=1',
        whereArgs: [userId],
      );
      if (await txn.update(
            _table,
            {'is_current': 1},
            where: 'user_id=? AND id=?',
            whereArgs: [userId, id],
          ) !=
          1) {
        throw StateError('Missing semester');
      }
    });
  }
}
