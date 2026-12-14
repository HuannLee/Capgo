import 'dart:io';

import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/core/network/network_info.dart';
import 'package:capgo/features/study/data/deadline_file_store.dart';
import 'package:capgo/features/study/data/sqlite_deadline_repository.dart';
import 'package:capgo/features/study/domain/study_deadline.dart';
import 'package:capgo/features/study/presentation/study_file_actions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite/sqflite.dart';

class _AppDatabase extends Mock implements AppDatabase {}

class _Database extends Mock implements Database {}

class _Network extends Mock implements NetworkInfo {}

void main() {
  const table = 'deadlines_local';
  const owner = 'user_id = ? AND id = ?';
  const args = ['account', 'deadline'];
  const old = {
    'id': 'deadline',
    'course_name': 'Cơ sở dữ liệu',
    'title': 'SQL',
    'due_at': '2026-12-12T09:00:00Z',
    'status': 'todo',
  };
  late Directory root;
  late _AppDatabase database;
  late _Database db;
  late DeadlineFileStore files;
  late SqliteDeadlineRepository repository;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('deadline-test-');
    database = _AppDatabase();
    db = _Database();
    when(() => database.database).thenAnswer((_) async => db);
    files = DeadlineFileStore(documentsDirectory: () async => root);
    repository = SqliteDeadlineRepository(database, files);
  });

  tearDown(() => root.delete(recursive: true));

  test('Nộp offline ghi đường dẫn sau khi sao chép và mở được bản sao', () async {
    final original = await File(
      '${root.path}/input.txt',
    ).writeAsString('Bài làm');
    final row = <String, Object?>{...old};
    when(
      () => db.update(
        table,
        any(),
        where:
            "$owner AND status <> 'submitted' AND origin <> 'personal' AND submission_file_path IS NULL",
        whereArgs: args,
      ),
    ).thenAnswer((call) async {
      final fields = call.positionalArguments[1] as Map<String, Object?>;
      final stored = await files.resolve(
        fields['submission_file_path'] as String,
      );
      expect(await stored.readAsString(), 'Bài làm');
      row.addAll(fields);
      return 1;
    });
    when(
      () => db.query(table, where: owner, whereArgs: args),
    ).thenAnswer((_) async => [row]);

    final result = await repository.submit(
      'account',
      'deadline',
      SubmissionFile(name: 'Bài làm.txt', path: original.path),
    );
    expect(result.isRight(), isTrue);
    await original.delete();

    final reloaded = await repository.find('account', 'deadline');
    final deadline = reloaded.getRight().toNullable()!;
    expect(deadline.status, DeadlineStatus.submitted);
    expect(deadline.submissionName, 'Bài làm.txt');
    final network = _Network();
    final actions = StudyFileActions(
      files,
      network,
      openLocal: (path) async {
        expect(await File(path).readAsString(), 'Bài làm');
        return StudyOpenResult.opened;
      },
    );
    expect(
      await actions.openSubmission(deadline.submissionPath!),
      StudyOpenResult.opened,
    );
    verifyZeroInteractions(network);
  });

  test('Lỗi sao chép giữ nguyên SQLite', () async {
    final result = await repository.submit(
      'account',
      'deadline',
      SubmissionFile(name: 'missing.txt', path: '${root.path}/missing.txt'),
    );
    expect(result.isLeft(), isTrue);
    verifyZeroInteractions(db);
  });

  test('SQLite từ chối thì xóa bản sao chưa được ghi nhận', () async {
    final original = await File(
      '${root.path}/input.txt',
    ).writeAsString('Bài làm');
    File? stored;
    when(
      () => db.update(
        table,
        any(),
        where:
            "$owner AND status <> 'submitted' AND origin <> 'personal' AND submission_file_path IS NULL",
        whereArgs: args,
      ),
    ).thenAnswer((call) async {
      final changes = call.positionalArguments[1] as Map<String, Object?>;
      stored = await files.resolve(changes['submission_file_path'] as String);
      return 0;
    });
    final result = await repository.submit(
      'account',
      'deadline',
      SubmissionFile(name: 'input.txt', path: original.path),
    );
    expect(result.isLeft(), isTrue);
    expect(await stored!.exists(), isFalse);
    expect(await original.exists(), isTrue);
  });
}
