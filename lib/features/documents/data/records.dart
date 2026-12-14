import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../document_store.dart';

String stamp() => DateTime.now().toUtc().toIso8601String();
String newId() => const Uuid().v4();

Future<File> localFile(RowData row) async {
  final path = row['local_path'] as String?;
  if (path == null ||
      !RegExp(r'^documents/[\w-]+\.[a-zA-Z0-9]+$').hasMatch(path)) {
    throw const FormatException('Không tìm thấy bản sao trên máy.');
  }
  final f = File(p.join((await getApplicationDocumentsDirectory()).path, path));
  if (!await f.exists()) {
    throw const FormatException('File không còn trên máy.');
  }
  return f;
}

extension Records on DocumentStore {
  Future<RowData?> find(Object id) async => (await db.query(
    'documents_local',
    where: 'user_id=? AND id=?',
    whereArgs: [owner, id],
  )).firstOrNull;
  Future<void> patch(Object id, RowData values) async {
    if (await db.update(
          'documents_local',
          values,
          where: 'user_id=? AND id=?',
          whereArgs: [owner, id],
        ) !=
        1) {
      throw StateError('Missing document');
    }
  }

  Future<List<RowData>> history(Object id) => db.query(
    'document_versions_local',
    where: 'user_id=? AND document_id=?',
    whereArgs: [owner, id],
    orderBy: 'version_number DESC',
  );

  Future<void> save(RowData input, {String? summary, String? replaceId}) async {
    final row = Map<String, Object?>.of(input);
    if (row['user_id'] != owner || row['remote_owner'] != null) {
      throw StateError('Read only');
    }
    final id = row['id'];
    final snapshot = jsonEncode({
      for (final k in [
        'title',
        'body_json',
        'content_text',
        'course_id',
        'course_name',
        'folder_name',
      ])
        k: row[k],
    });
    await db.transaction((txn) async {
      final args = [owner, id];
      final last = (await txn.query(
        'document_versions_local',
        where: 'user_id=? AND document_id=?',
        whereArgs: args,
        orderBy: 'version_number DESC',
        limit: 1,
      )).firstOrNull;
      final previous = (await txn.query(
        'documents_local',
        where: 'user_id=? AND id=?',
        whereArgs: args,
      )).firstOrNull;
      if (previous != null && !personalDocument(previous)) {
        throw StateError('Read only');
      }
      if (row.containsKey('course_id') || replaceId != null) {
        await prepareResource(txn, row, replaceId);
      }
      final now = stamp();
      row['updated_at'] = now;
      row['pending'] =
          row['access_level'] != 'private' ||
              previous?['published_access'] != null ||
              previous?['pending'] == 1
          ? 1
          : 0;
      for (final key in [
        'published_access',
        'is_saved',
        'current_page',
        'page_count',
        'read_at',
        'bookmarks',
        'annotations_json',
      ]) {
        row.remove(key);
      }
      if (previous == null) {
        await txn.insert('documents_local', row);
      } else {
        await txn.update(
          'documents_local',
          row,
          where: 'user_id=? AND id=?',
          whereArgs: args,
        );
      }
      if (row['body_json'] != null &&
          (last?['content_snapshot'] != snapshot || summary != null)) {
        final number = ((last?['version_number'] as int?) ?? 0) + 1;
        await txn.insert('document_versions_local', {
          'user_id': owner,
          'document_id': id,
          'version_number': number,
          'summary': summary ?? (number == 1 ? 'Tạo mới' : 'Cập nhật nội dung'),
          'created_at': now,
          'content_snapshot': snapshot,
        });
      }
    });
  }

  Future<void> remove(RowData row) async {
    final current = await find(row['id']!);
    if (current == null || !personalDocument(current)) {
      throw StateError('Read only');
    }
    await db.transaction((txn) async {
      final args = [owner, current['id']];
      if (current['pending'] == 1 || current['published_access'] != null) {
        await txn.insert('document_revocations', {
          'user_id': owner,
          'document_id': current['id'],
          'object_key': current['local_path'] == null
              ? null
              : '$owner/${current['id']}/file',
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await txn.delete(
        'document_versions_local',
        where: 'user_id=? AND document_id=?',
        whereArgs: args,
      );
      await txn.delete(
        'documents_local',
        where: 'user_id=? AND id=?',
        whereArgs: args,
      );
    });
    if (current['local_path'] != null) {
      try {
        await (await localFile(current)).delete();
      } on FormatException {
        return;
      }
    }
  }
}
