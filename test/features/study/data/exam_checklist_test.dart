import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/features/study/data/repositories/exam_repository_impl.dart';
import 'package:capgo/features/study/domain/entities/exam.dart';
import 'package:capgo/features/study/domain/usecases/exam_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite/sqflite.dart';

class _AppDb extends Mock implements AppDatabase {}

class _Database extends Mock implements Database {}

class _Transaction extends Mock implements Transaction {}

void main() {
  setUpAll(() => registerFallbackValue((Transaction txn) async {}));

  test(
    'Repository lưu và đọc lại trạng thái riêng của từng buổi thi',
    () async {
      final appDb = _AppDb();
      final db = _Database();
      final txn = _Transaction();
      final stored = <String, String?>{
        'exam1': 'Thẻ sinh viên\n Bút ',
        'exam2': null,
      };
      final loadExam = GetExamDetailsUseCase(ExamRepositoryImpl(appDb));
      final checklist = ManageExamChecklistUseCase(ExamRepositoryImpl(appDb));
      when(() => appDb.database).thenAnswer((_) async => db);
      when(() => db.transaction<void>(any())).thenAnswer((call) {
        final action =
            call.positionalArguments.first
                as Future<void> Function(Transaction);
        return action(txn);
      });
      List<Map<String, Object?>> rows(Invocation call) {
        final sql = call.positionalArguments[0] as String;
        expect(sql, contains('course.user_id = ? AND course.semester_id = ?'));
        expect(sql, contains('AND exam.id = ?'));
        final [userId, semesterId, examId] =
            call.positionalArguments[1] as List<Object?>;
        if (userId != 'student' ||
            semesterId != 's1' ||
            !stored.containsKey(examId)) {
          return [];
        }
        return [
          {
            'id': examId,
            'course_name': 'Đại số',
            'starts_at': '2026-12-12T08:00:00.000',
            'checklist': stored[examId],
          },
        ];
      }

      when(
        () => db.rawQuery(any(), any()),
      ).thenAnswer((call) async => rows(call));
      when(
        () => txn.rawQuery(any(), any()),
      ).thenAnswer((call) async => rows(call));
      when(
        () => txn.update(
          'exams_local',
          any(),
          where: 'id = ?',
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer((call) async {
        final args = call.namedArguments[#whereArgs] as List<Object?>;
        final values = call.positionalArguments[1] as Map<String, Object?>;
        stored[args.single as String] = values['checklist'] as String;
        return 1;
      });

      Future<List<ExamChecklistItem>> read(String id) async => (await loadExam(
        userId: 'student',
        semesterId: 's1',
        examId: id,
      ))!.details.checklist;
      Future<void> add(String title, {String userId = 'student'}) => checklist
          .add(userId: userId, semesterId: 's1', examId: 'exam1', title: title);
      Future<void> toggle(bool completed) => checklist.setCompleted(
        userId: 'student',
        semesterId: 's1',
        examId: 'exam1',
        index: 2,
        completed: completed,
      );

      expect(await read('exam2'), isEmpty);
      expect((await read('exam1')).map((item) => item.title), [
        'Thẻ sinh viên',
        'Bút',
      ]);
      await expectLater(add('   '), throwsArgumentError);
      await expectLater(
        add('Việc ngoài phạm vi', userId: 'other'),
        throwsStateError,
      );
      expect(stored['exam1'], 'Thẻ sinh viên\n Bút ');

      await add(' Ôn ma trận ');
      expect((await read('exam1')).last.title, 'Ôn ma trận');
      expect((await read('exam1')).last.completed, isFalse);
      await toggle(true);
      expect((await read('exam1')).last.completed, isTrue);
      await toggle(false);
      expect((await read('exam1')).last.completed, isFalse);
      expect(await read('exam2'), isEmpty);
      expect(stored['exam2'], isNull);
    },
  );
}
