import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/features/study/data/repositories/exam_repository_impl.dart';
import 'package:capgo/features/study/domain/entities/exam.dart';
import 'package:capgo/features/study/domain/usecases/exam_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite/sqflite.dart';

class _AppDb extends Mock implements AppDatabase {}

class _Db extends Mock implements Database {}

class _Transaction extends Mock implements Transaction {}

void main() {
  setUpAll(() => registerFallbackValue((Transaction txn) async {}));

  test(
    'Đọc chủ đề qua repository cục bộ theo ID buổi thi, kể cả dữ liệu cũ',
    () async {
      final appDb = _AppDb();
      final db = _Db();
      final txn = _Transaction();
      final stored = <String, Map<String, Object?>>{
        'legacy': {
          'id': 'legacy',
          'course_id': 'algebra',
          'starts_at': '2026-12-12T08:00:00.000',
          'topics': null,
        },
      };
      when(() => appDb.database).thenAnswer((_) async => db);
      when(() => db.transaction<void>(any())).thenAnswer((call) {
        final operation =
            call.positionalArguments.single
                as Future<void> Function(Transaction);
        return operation(txn);
      });
      when(
        () => txn.query(
          'courses_local',
          columns: ['id'],
          where: 'id = ? AND user_id = ? AND semester_id = ?',
          whereArgs: ['algebra', 'student', 's1'],
          limit: 1,
        ),
      ).thenAnswer(
        (_) async => [
          {'id': 'algebra'},
        ],
      );
      when(() => txn.insert('exams_local', any())).thenAnswer((call) async {
        final row = call.positionalArguments[1] as Map<String, Object?>;
        expect(row['course_id'], 'algebra');
        stored[row['id'] as String] = Map.of(row);
        return stored.length;
      });
      when(() => db.rawQuery(any(), any())).thenAnswer((call) async {
        final sql = call.positionalArguments[0] as String;
        expect(
          sql,
          contains(
            'JOIN courses_local AS course ON course.id = exam.course_id',
          ),
        );
        expect(sql, contains('course.user_id = ? AND course.semester_id = ?'));
        expect(sql, contains('AND exam.id = ?'));
        final [userId, semesterId, examId] =
            call.positionalArguments[1] as List<Object?>;
        final row = stored[examId];
        if (userId != 'student' || semesterId != 's1' || row == null) return [];
        return [
          {...row, 'course_name': 'Đại số'},
        ];
      });

      final add = CreateExamUseCase(ExamRepositoryImpl(appDb));
      for (final (day, topics) in [
        (13, 'Ma trận\nĐịnh thức'),
        (14, 'Không gian vector'),
      ]) {
        await add(
          userId: 'student',
          semesterId: 's1',
          courseId: 'algebra',
          date: DateTime(2026, 12, day),
          minuteOfDay: 480,
          details: ExamDetails(topics: topics),
        );
      }
      final [firstId, secondId] = stored.keys
          .where((id) => id != 'legacy')
          .toList();
      expect(stored[firstId]?['topics'], 'Ma trận\nĐịnh thức');
      expect(stored[secondId]?['topics'], 'Không gian vector');

      final get = GetExamDetailsUseCase(ExamRepositoryImpl(appDb));
      Future<ExamProfile?> read(String id) =>
          get(userId: 'student', semesterId: 's1', examId: id);
      expect((await read(firstId))?.details.topics, 'Ma trận\nĐịnh thức');
      expect((await read(secondId))?.details.topics, 'Không gian vector');
      final legacy = await read('legacy');
      expect(legacy?.exam.id, 'legacy');
      expect(legacy?.details.topics, isNull);
      expect(
        await get(userId: 'other', semesterId: 's1', examId: firstId),
        isNull,
      );
    },
  );
}
