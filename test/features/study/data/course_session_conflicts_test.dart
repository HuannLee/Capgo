import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/features/study/data/repositories/course_repository_impl.dart';
import 'package:capgo/features/study/domain/course_session_conflicts.dart';
import 'package:capgo/features/study/domain/entities/course.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite/sqflite.dart';

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockDatabase extends Mock implements Database {}

class _MockTransaction extends Mock implements Transaction {}

void main() {
  const session = CourseSession(
    classCode: 'L1',
    weekday: DateTime.monday,
    startMinute: 480,
    endMinute: 600,
  );
  late CourseRepositoryImpl repo;
  late _MockTransaction txn;
  late List<Map<String, Object?>> rows;

  Map<String, Object?> row({
    String id = 'other',
    String userId = 'student',
    String semesterId = 's1',
    int weekday = DateTime.monday,
    int start = 480,
    int end = 600,
  }) => {
    'id': id,
    'user_id': userId,
    'semester_id': semesterId,
    'code': 'MA101',
    'name': 'Đại số',
    'credits': 3,
    'class_code': 'L2',
    'class_weekday': weekday,
    'class_start_minute': start,
    'class_end_minute': end,
  };

  Future<void> save() => repo.saveSession(
    userId: 'student',
    semesterId: 's1',
    courseId: 'edited',
    session: session,
  );

  setUpAll(() {
    registerFallbackValue((Transaction txn) async {});
  });

  setUp(() {
    rows = [];
    final appDb = _MockAppDatabase();
    final db = _MockDatabase();
    txn = _MockTransaction();
    repo = CourseRepositoryImpl(appDb);
    when(() => appDb.database).thenAnswer((_) async => db);
    when(() => db.transaction<void>(any())).thenAnswer((call) {
      final operation =
          call.positionalArguments.single as Future<void> Function(Transaction);
      return operation(txn);
    });
    when(
      () => txn.query(
        'courses_local',
        where: 'user_id = ? AND semester_id = ?',
        whereArgs: ['student', 's1'],
        orderBy: 'code COLLATE NOCASE',
      ),
    ).thenAnswer(
      (_) async => rows
          .where(
            (row) => row['user_id'] == 'student' && row['semester_id'] == 's1',
          )
          .toList(),
    );
    when(
      () => txn.update(
        'courses_local',
        any(),
        where: 'id = ? AND user_id = ? AND semester_id = ?',
        whereArgs: ['edited', 'student', 's1'],
      ),
    ).thenAnswer((_) async => 1);
  });

  for (final (label, start, end, overlapStart, overlapEnd) in const [
    ('trùng một phần', 540, 660, 540, 600),
    ('trùng hoàn toàn', 480, 600, 480, 600),
  ]) {
    test(
      '$label báo chính xác khoảng giao và giữ nguyên lịch đã lưu',
      () async {
        rows.addAll([
          row(id: 'edited', start: 660, end: 720),
          row(start: start, end: end),
        ]);
        await expectLater(
          save(),
          throwsA(
            isA<CourseSessionConflicts>().having(
              (error) => error.conflicts,
              'môn và khung giờ bị trùng',
              [
                (
                  courseName: 'Đại số',
                  startMinute: overlapStart,
                  endMinute: overlapEnd,
                ),
              ],
            ),
          ),
        );
        verifyNever(
          () => txn.update(
            'courses_local',
            any(),
            where: any(named: 'where'),
            whereArgs: any(named: 'whereArgs'),
          ),
        );
      },
    );
  }

  final allowed = {
    'nối giờ': row(start: 600, end: 660),
    'khác thứ': row(weekday: DateTime.tuesday),
    'khác học kỳ': row(semesterId: 's2'),
    'khác tài khoản': row(userId: 'other-user'),
    'sửa chính môn đó': row(id: 'edited'),
  };
  for (final entry in allowed.entries) {
    test('${entry.key} cho phép lưu', () async {
      rows.add(entry.value);
      await save();
      verify(
        () => txn.update(
          'courses_local',
          any(),
          where: 'id = ? AND user_id = ? AND semester_id = ?',
          whereArgs: ['edited', 'student', 's1'],
        ),
      ).called(1);
    });
  }
}
