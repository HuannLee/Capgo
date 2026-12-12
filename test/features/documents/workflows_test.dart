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
  final dir = await Directory.systemTemp.createTemp('capgo17');
  await databaseFactory.setDatabasesPath(dir.path);
  final file = '${dir.path}/capgo_offline.db';
  if (version != null) {
    final backup = Platform.environment['CAPGO_V14_FIXTURE'];
    if (backup != null) {
      await File(backup).copy(file);
    }
    final old = await databaseFactory.openDatabase(file);
    await old.execute(
      'CREATE TABLE IF NOT EXISTS documents_local(id TEXT PRIMARY KEY,user_id TEXT,title TEXT,doc_type TEXT,content_text TEXT,updated_at TEXT,ocr_latency_ms INTEGER,course_id TEXT,local_path TEXT)',
    );
    await old.execute(
      "INSERT INTO documents_local (id,user_id,title,doc_type,updated_at,local_path) VALUES ('test-old','a','a.pdf','pdf','now','documents/old.pdf')",
    );
    for (final table in [
      'study_sessions_local',
      'flashcards_local',
      'quiz_questions_local',
    ]) {
      await old.execute(
        'CREATE TABLE IF NOT EXISTS $table(id TEXT PRIMARY KEY)',
      );
    }
    await old.setVersion(version);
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
  for (final version in [14, 16]) {
    test(
      'migrates v$version without losing paths or unrelated tables',
      () async {
        final db = await fresh(version: version);
        expect(await db.getVersion(), 17);
        expect(
          (await DocumentStore(db, 'a').find('test-old'))?['local_path'],
          'documents/old.pdf',
        );
        expect(
          (await db.rawQuery('pragma integrity_check')).first.values.single,
          'ok',
        );
        for (final t in [
          'study_sessions_local',
          'flashcards_local',
          'quiz_questions_local',
        ]) {
          await db.query(t, limit: 1);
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
