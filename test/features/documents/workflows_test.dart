import 'dart:convert';
import 'dart:io';
import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/features/documents/data/export.dart';
import 'package:capgo/features/documents/data/records.dart';
import 'package:capgo/features/documents/document_store.dart';
import 'package:capgo/features/documents/domain/content.dart';
import 'package:capgo/features/documents/presentation/editor.dart';
import 'package:capgo/features/documents/presentation/mindmap.dart';
import 'package:capgo/features/documents/presentation/rich_note.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Database> fresh({int? version}) async {
  final dir = await Directory.systemTemp.createTemp('capgo18');
  await databaseFactory.setDatabasesPath(dir.path);
  final file = '${dir.path}/capgo_offline.db';
  if (version != null) {
    final backup = Platform.environment['CAPGO_V${version}_FIXTURE'];
    if (backup != null) await File(backup).copy(file);
    final old = await databaseFactory.openDatabase(file);
    if (backup == null) {
      await old.execute(
        'CREATE TABLE courses_local(id TEXT PRIMARY KEY, grade_components TEXT)',
      );
      await old.execute(
        'CREATE TABLE documents_local(id TEXT PRIMARY KEY,user_id TEXT,title TEXT,doc_type TEXT,content_text TEXT,updated_at TEXT,ocr_latency_ms INTEGER,course_id TEXT,file_url TEXT,resource_kind TEXT)',
      );
      if (version != 16) {
        await old.execute(
          'ALTER TABLE documents_local ADD COLUMN local_path TEXT',
        );
      }
      if (version == 16) {
        await old.execute(
          'CREATE TABLE study_sessions_local(user_id TEXT NOT NULL,id TEXT NOT NULL,intervals TEXT NOT NULL,PRIMARY KEY(user_id,id))',
        );
      }
      if (version == 17) {
        for (final col in ['body_json', 'annotations_json', 'bookmarks']) {
          await old.execute('ALTER TABLE documents_local ADD COLUMN $col TEXT');
        }
        await old.execute(
          'CREATE TABLE document_versions_local(user_id TEXT NOT NULL,document_id TEXT NOT NULL,version_number INTEGER NOT NULL,content_snapshot TEXT NOT NULL,summary TEXT NOT NULL,created_at TEXT NOT NULL,PRIMARY KEY(user_id,document_id,version_number))',
        );
      }
      await old.setVersion(version);
    }
    expect(await old.getVersion(), version);
    await old.insert('documents_local', {
      'id': 'test-old',
      'user_id': 'a',
      'title': 'a.pdf',
      'doc_type': 'pdf',
      'updated_at': 'now',
      'file_url': 'remote/a.pdf',
      if (version != 16) 'local_path': 'documents/old.pdf',
      if (version == 17) ...{
        'annotations_json': '[{"page":2}]',
        'bookmarks': '[2]',
      },
    });
    if (version == 16) {
      await old.insert('study_sessions_local', {
        'user_id': 'a',
        'id': 'session',
        'intervals': '[25]',
      });
    }
    if (version == 17) {
      for (final type in ['note', 'mindmap']) {
        await old.insert('documents_local', {
          'id': type,
          'user_id': 'a',
          'title': type,
          'doc_type': type,
          'updated_at': 'now',
          'body_json': jsonEncode({'type': type}),
        });
        await old.insert('document_versions_local', {
          'document_id': type,
          'user_id': 'a',
          'version_number': 1,
          'summary': 'start',
          'created_at': 'now',
          'content_snapshot': type,
        });
      }
    }
    await old.close();
  }
  final db = await AppDatabase().database;
  addTearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });
  return db;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  for (final version in <int?>[null, 14, 16, 17]) {
    test(
      version == null ? 'creates combined schema' : 'upgrades v$version to v18',
      () async {
        final db = await fresh(version: version);
        expect(await db.getVersion(), 18);
        expect(
          (await db.rawQuery('pragma integrity_check')).single.values.single,
          'ok',
        );
        await db.query(
          'documents_local',
          columns: [
            'local_path',
            'file_url',
            'course_id',
            'annotations_json',
            'body_json',
            'bookmarks',
          ],
        );
        await db.query('document_versions_local', columns: ['version_number']);
        await db.query(
          'flashcards_local',
          columns: ['front_text', 'next_review_at'],
        );
        for (final table in [
          'study_goals_local',
          'exam_review_plans_local',
          'study_sessions_local',
          'flashcard_decks_local',
          'flashcard_review_days_local',
          'document_revocations',
          'gpa_targets_local',
        ]) {
          await db.query(table, limit: 1);
        }
        if (version == null) return;
        final store = DocumentStore(db, 'a');
        final old = (await store.find('test-old'))!;
        expect(old['file_url'], 'remote/a.pdf');
        if (version != 16) expect(old['local_path'], 'documents/old.pdf');
        if (version == 16) {
          expect(
            (await db.query(
              'study_sessions_local',
              where: "id='session'",
            )).single['intervals'],
            '[25]',
          );
        }
        if (version == 17) {
          expect(old['annotations_json'], '[{"page":2}]');
          expect(old['bookmarks'], '[2]');
          for (final type in ['note', 'mindmap']) {
            expect(bodyOf((await store.find(type))!)['type'], type);
            expect(
              (await store.history(type)).single['content_snapshot'],
              type,
            );
          }
        }
      },
    );
  }

  test('Version dedup, restore and user isolation', () async {
    final db = await fresh();
    final a = DocumentStore(db, 'a'), b = DocumentStore(db, 'b');
    final RowData row = {
      'id': 'n',
      'user_id': 'a',
      'doc_type': 'note',
      'title': 'Một',
      'access_level': 'private',
      'body_json': '{"text":"a"}',
    };
    await a.save(row);
    await a.save(row);
    await a.save({...row, 'title': 'Hai', 'body_json': '{"text":"b"}'});
    expect(await a.history('n'), hasLength(2));
    await a.save(row, summary: 'Khôi phục');
    expect(await a.history('n'), hasLength(3));
    expect(await b.list(), isEmpty);
    expect(await b.history('n'), isEmpty);
    await expectLater(b.save(row), throwsStateError);
    await expectLater(b.patch('n', {'title': 'x'}), throwsStateError);
    await b.toggle(row);
    expect((await a.find('n'))?['is_saved'], 0);
    await a.remove(row);
    expect(await a.history('n'), isEmpty);
  });
  test('PDF position, bookmarks and annotation roundtrip', () async {
    final a = DocumentStore(await fresh(), 'a');
    await a.save({
      'id': 'p',
      'user_id': 'a',
      'doc_type': 'pdf',
      'title': 'a.pdf',
      'access_level': 'private',
    });
    final r = ReadingState(1, 12, {}).go(7);
    r.toggle();
    final mark = {'x': 0.32, 'y': 0.56, 'page': 7, 'type': 'Tô sáng'};
    await a.patch('p', {
      ...r.fields(),
      'annotations_json': jsonEncode([mark]),
    });
    final row = (await a.find('p'))!;
    expect(row['current_page'], 7);
    expect(row['bookmarks'], '[7]');
    expect(jsonDecode(row['annotations_json'] as String), [mark]);
    r.toggle();
    expect(r.marks, isEmpty);
    expect(r.go(20).page, 12);
  });
  test(
    'Mindmap stores position, rejects cycles and removes descendants',
    () async {
      final root = rootNode('Gốc'), a = rootNode('A'), b = rootNode('B');
      final nodes = Branches([root, a, b]);
      a['parent'] = root['id'];
      b['parent'] = root['id'];
      b['x'] = 310.0;
      expect(nodes.connect(b, a), isTrue);
      expect(nodes.connect(a, b), isFalse);
      final store = DocumentStore(await fresh(), 'me');
      await store.save({
        'user_id': 'me',
        'id': 'map',
        'doc_type': 'mindmap',
        'title': 'T',
        'body_json': jsonEncode({'nodes': nodes.nodes}),
        'access_level': 'private',
      });
      expect(bodyOf((await store.find('map'))!)['nodes'], nodes.nodes);
      nodes.remove(a);
      expect(nodes.nodes, [root]);
    },
  );
  test('Rich text keeps spans after insertion and serialization', () {
    final c = NoteController({'text': 'ghi chú'});
    c.selection = const TextSelection(baseOffset: 4, extentOffset: 7);
    c.toggle('b');
    c.toggle('u');
    c.list(false);
    final restored = NoteController(jsonDecode(jsonEncode(c.encode())));
    expect(restored.text, '• ghi chú');
    expect(restored.runs.first['a'], 6);
    c.dispose();
    restored.dispose();
  });
  test(
    'OCR normalizes line endings and exports Vietnamese across pages',
    () async {
      expect(cleanText('  A\r\nB  '), 'A\nB');
      await expectLater(exportText('T', ' '), throwsFormatException);
      final data = await exportText(
        'Tài liệu tiếng Việt',
        'Đại số · Ứng dụng tiếng Việt\n' * 170,
      );
      final source = latin1.decode(data);
      expect(source, startsWith('%PDF'));
      expect(
        RegExp(r'/Type\s*/Page\b').allMatches(source).length,
        greaterThan(1),
      );
      expect(uniqueTitle('A.pdf', ['a.PDF']), 'A (2).pdf');
    },
  );
  testWidgets('Debounced autosave persists formatted content', (t) async {
    final db = (await t.runAsync(() => fresh()))!;
    final store = DocumentStore(db, 'a');
    await t.pumpWidget(
      MaterialApp(
        home: Editor(
          store,
          {
            'user_id': 'a',
            'id': 'a',
            'title': 'Tên',
            'doc_type': 'note',
            'updated_at': 'now',
            'access_level': 'private',
          },
          const [],
          const [],
          (_, _) async {},
        ),
      ),
    );
    await t.enterText(find.byType(TextField).last, 'Xin chào');
    await t.pump(const Duration(milliseconds: 900));
    final row = await t.runAsync(() => store.find('a'));
    expect(row?['content_text'], 'Xin chào');
    await t.pump();
  });
}
