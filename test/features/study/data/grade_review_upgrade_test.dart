import 'dart:io';
import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/features/study/data/sqlite_grade_store.dart';
import 'package:capgo/features/study/data/sqlite_self_study_repository.dart';
import 'package:capgo/features/study/domain/grades.dart';
import 'package:capgo/features/study/domain/exam_review_plan.dart';
import 'package:capgo/features/study/domain/entities/exam.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  for (final version in [18, 19]) {
    test(
      'Nâng v$version lên v21 giữ điểm, lịch, tài liệu và kế hoạch cũ',
      () async {
        final root = await Directory.systemTemp.createTemp('grades');
        await databaseFactory.setDatabasesPath(root.path);
        final old = await AppDatabase().database;
        await old.execute(
          'ALTER TABLE gpa_targets_local DROP COLUMN grade_scale',
        );
        if (version == 18) {
          await old.execute('ALTER TABLE deadlines_local DROP COLUMN origin');
          await old.execute(
            'ALTER TABLE courses_local DROP COLUMN personal_meet_url',
          );
        }
        await old.insert('gpa_targets_local', {'user_id': 'u', 'target': 3.5});
        await old.insert('semesters_local', {
          'id': 's',
          'user_id': 'u',
          'name': 'A',
          'academic_year': '2027',
          'updated_at': 'now',
        });
        await old.insert('courses_local', {
          'id': 'c',
          'user_id': 'u',
          'semester_id': 's',
          'name': 'DB',
          'code': 'DB',
          'credits': 3,
          'gpa_4': 3.0,
          'updated_at': 'now',
        });
        await old.insert('documents_local', {
          'id': 'd',
          'user_id': 'u',
          'title': 'SQL',
          'doc_type': 'pdf',
          'course_id': 'c',
          'local_path': 'documents/a.pdf',
          'updated_at': 'now',
        });
        await old.insert('deadlines_local', {
          'id': 'a',
          'user_id': 'u',
          'title': 'A',
          'course_name': 'DB',
          'due_at': '2027-01-01',
          'status': 'submitted',
          'submission_file_path': 'saved.txt',
          'updated_at': 'now',
        });
        final start = DateTime(2030, 1, 3, 9);
        await old.insert('exams_local', {
          'id': 'e',
          'course_id': 'c',
          'starts_at': start.toIso8601String(),
        });
        await old.insert('exam_review_plans_local', {
          'user_id': 'u',
          'exam_id': 'e',
          'course_name': 'DB',
          'starts_at': start.toIso8601String(),
          'minutes_per_day': 50,
          'weekdays': '[2]',
          'days': '[{"date":"2030-01-01","topics":["SQL"]}]',
        });
        await old.setVersion(version);
        await old.close();
        final app = AppDatabase();
        final db = await app.database;
        addTearDown(() async {
          await db.close();
          await root.delete(recursive: true);
        });
        expect(await db.getVersion(), 21);
        expect((await db.query('courses_local')).single['gpa_4'], 3);
        expect(
          (await db.query('documents_local')).single['local_path'],
          'documents/a.pdf',
        );
        expect(
          (await db.query('deadlines_local')).single['submission_file_path'],
          'saved.txt',
        );
        final grades = SqliteGradeStore(app);
        expect(await grades.loadTarget('u'), 3.5);
        await grades.saveTarget(
          'u',
          3.5,
          rules: const GradeScale(thresholds: [9, 8, 7, 6.5, 5.5, 5, 4, 0]),
        );
        await grades.saveTarget('u', 3.6);
        expect((await grades.scale('u')).convert(8.7).letter, 'B+');
        expect((await grades.scale('v')).convert(8.7).letter, 'A');
        final plans = SqliteSelfStudyRepository(app);
        expect((await plans.plans('u')).single.topics, ['SQL']);
        final day = DateTime(2030, 1, 1);
        final plan = ExamReviewPlan.build(
          profile: (
            exam: Exam(
              id: 'e',
              courseName: 'DB',
              courseId: 'c',
              startsAt: start,
            ),
            details: const ExamDetails(topics: 'SQL'),
          ),
          now: day,
          minutesPerDay: 50,
          weekdays: {2},
          durations: {'SQL': 35},
        );
        await plans.savePlan('u', plan);
        await plans.savePlan('u', plan.toggle('SQL', true));
        expect(
          (await plans.sessionsOn(
            'u',
            day,
            courseId: 'c',
            completed: true,
          )).single.minutes,
          35,
        );
        expect(await plans.plans('v'), isEmpty);
        await expectLater(plans.savePlan('v', plan), throwsFormatException);
        await plans.deletePlan('v', 'e');
        expect(await plans.plans('u'), hasLength(1));
        await plans.deletePlan('u', 'e');
        expect(await plans.plans('u'), isEmpty);
      },
    );
  }
}
