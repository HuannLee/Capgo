import 'dart:io';
import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/features/study/data/deadline_file_store.dart';
import 'package:capgo/features/study/data/deadline_schema.dart';
import 'package:capgo/features/study/data/repositories/semester_repository_impl.dart';
import 'package:capgo/features/study/data/sqlite_deadline_repository.dart';
import 'package:capgo/features/study/data/sqlite_study_course_repository.dart';
import 'package:capgo/features/study/domain/study_deadline.dart';
import 'package:capgo/features/study/domain/study_course.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  late Directory root;
  late Database db;
  late SemesterRepositoryImpl semesters;
  late SqliteDeadlineRepository tasks;
  late SqliteStudyCourseRepository courses;
  late DeadlineFileStore files;
  Future<String> semester(String owner, String name) async {
    await semesters.create(userId: owner, name: name, academicYear: '2026');
    return (await semesters.list(owner)).singleWhere((s) => s.name == name).id;
  }

  Future<void> course(String owner, String term, String id) async {
    await db.insert('courses_local', {
      'user_id': owner,
      'semester_id': term,
      'name': 'Toán',
      'code': id,
      'credits': 3,
      'id': id,
      'completion_percent': 87,
      'updated_at': 'now',
    });
  }

  setUp(() async {
    root = await Directory.systemTemp.createTemp('study19');
    await databaseFactory.setDatabasesPath(root.path);
    final app = AppDatabase();
    db = await app.database;
    semesters = SemesterRepositoryImpl(app);
    courses = SqliteStudyCourseRepository(app);
    files = DeadlineFileStore(documentsDirectory: () async => root);
    tasks = SqliteDeadlineRepository(app, files);
  });
  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  test('Chỉ một kỳ hiện tại mỗi tài khoản, đổi sai phải rollback', () async {
    final a = await semester('u', 'A'),
        b = await semester('u', 'B'),
        x = await semester('v', 'X');
    await course('u', a, 'a');
    await course('u', b, 'b');
    await course('v', x, 'x');
    expect((await courses.listCurrent('u')).single.id, 'a');
    await semesters.setCurrent('u', b);
    await expectLater(semesters.setCurrent('u', x), throwsStateError);
    expect((await courses.listCurrent('u')).single.id, 'b');
    expect((await courses.listCurrent('v')).single.id, 'x');
    await db.update('semesters_local', {'is_current': 0});
    await ensureDeadlineSchema(db);
    expect(await courses.listCurrent('u'), isEmpty);
    expect((await courses.listCurrent('v')).single.id, 'x');
  });

  test('CRUD, file, tiến độ và quyền bài cá nhân', () async {
    await course('u', await semester('u', 'A'), 'a');
    final c = (await courses.listCurrent('u')).single;
    final due = DateTime(2020);
    final src = await File('${root.path}/a.txt').writeAsString('offline');
    final file = SubmissionFile(name: 'a.txt', path: src.path);
    Future<String> save(
      String owner, {
      String? id,
      SubmissionFile? attachment,
    }) => tasks.savePersonal(
      owner,
      title: id == null ? 'Lab' : 'Lab 2',
      courseId: 'a',
      description: 'SQL',
      due: due,
      id: id,
      attachment: attachment,
    );
    final id = await save('u', attachment: file);
    Future<StudyDeadline> read() async => (await tasks.find(
      'u',
      id,
    )).getOrElse((_) => throw StateError('missing'));
    expect((await read()).courseId, 'a');
    expect(
      (await tasks.list('v')).getOrElse((_) => throw StateError('missing')),
      isEmpty,
    );
    await expectLater(save('v'), throwsStateError);
    await expectLater(
      tasks.changePersonal('v', id, PersonalAction.delete),
      throwsStateError,
    );
    await src.delete();
    await expectLater(
      save('u', id: id, attachment: file),
      throwsA(isA<FileSystemException>()),
    );
    await save('u', id: id);
    expect((await read()).title, 'Lab 2');
    expect(
      await (await files.resolve(
        (await read()).instructorFilePath!,
      )).readAsString(),
      'offline',
    );
    await tasks.changePersonal('u', id, PersonalAction.start);
    expect((await read()).status, DeadlineStatus.inProgress);
    expect(c.progressFor([await read()]), 0);
    await tasks.changePersonal('u', id, PersonalAction.complete);
    expect((await read()).lateCompletion, isTrue);
    expect(c.progressFor([await read()]), 100);
    await tasks.changePersonal('u', id, PersonalAction.reopen);
    expect(c.progressFor([await read()]), 0);
    await tasks.changePersonal('u', id, PersonalAction.delete);
    expect((await tasks.find('u', id)).isLeft(), isTrue);
  });

  test('Bài cũ không có quyền sửa, nộp đồng thời chỉ lưu một file', () async {
    await db.insert('deadlines_local', {
      'id': 'd',
      'user_id': 'u',
      'title': 'Lab',
      'course_name': 'SQL',
      'status': 'todo',
      'due_at': '2026-01-01',
      'updated_at': 'now',
    });
    await expectLater(
      tasks.changePersonal('u', 'd', PersonalAction.delete),
      throwsStateError,
    );
    final src = await File('${root.path}/a.txt').writeAsString('offline');
    final results = await Future.wait(
      List.generate(
        2,
        (_) => tasks.submit(
          'u',
          'd',
          SubmissionFile(name: 'a.txt', path: src.path),
        ),
      ),
    );
    expect(results.where((r) => r.isRight()), hasLength(1));
    await ensureDeadlineSchema(db);
    final saved = (await db.query('deadlines_local')).single;
    expect(saved['origin'], 'unknown');
    expect(
      await (await files.resolve(
        saved['submission_file_path'] as String,
      )).readAsString(),
      'offline',
    );
  });

  test('Tìm theo tên môn, lọc ID và phát hiện hạn', () {
    final item = StudyDeadline(
      id: 'a',
      courseId: 'c',
      courseName: 'Toán',
      title: 'Lab',
      dueAt: DateTime(2025),
      status: DeadlineStatus.todo,
    );
    expect(
      filterDeadlines(
        [item],
        now: DateTime(2026),
        courseId: 'c',
        query: 'TOÁN',
        status: DeadlineStatus.overdue,
      ),
      [item],
    );
    expect(
      filterDeadlines([item], now: DateTime(2026), courseId: 'd'),
      isEmpty,
    );
    expect(
      const StudyCourse(
        id: 'c',
        name: 'Toán',
        completionPercent: 92,
      ).progressFor([]),
      isNull,
    );
  });
}
