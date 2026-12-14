import 'dart:io';
import 'domain/content.dart';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

typedef RowData = Map<String, Object?>;

enum LibraryFilter {
  all('Tất cả'),
  saved('Đã lưu'),
  shared('Chia sẻ');

  const LibraryFilter(this.label);
  final String label;

  bool matches(RowData row, String query) {
    return (row['title'] as String).toLowerCase().contains(
          query.trim().toLowerCase(),
        ) &&
        switch (this) {
          all => true,
          saved => row['is_saved'] == 1,
          shared => published(row),
        };
  }
}

const accessLabels = {
  'private': 'Riêng tư',
  'friends': 'Bạn bè',
  'class': 'Lớp học',
};
const formats = ['pdf', 'docx', 'pptx', 'jpg', 'png'];
const maxBytes = 50 * 1024 * 1024;

String validateDocument(String name, int size) {
  final ext = p.extension(name).toLowerCase();
  if (!ext.startsWith('.') || !formats.contains(ext.substring(1))) {
    throw const FormatException('Chỉ hỗ trợ PDF, DOCX, PPTX, JPG và PNG.');
  }
  if (size <= 0 || size > maxBytes) {
    throw const FormatException(
      'File phải có dữ liệu và không vượt quá 50 MB.',
    );
  }
  return ext;
}

Future<void> copyDocument(
  File source,
  File target,
  String name,
  Future<void> Function(int) persist,
) async {
  final size = await source.length();
  validateDocument(name, size);
  await target.parent.create(recursive: true);
  try {
    await source.copy(target.path);
    if (await target.length() != size) {
      throw const FileSystemException('Incomplete copy');
    }
    await persist(size);
  } catch (_) {
    if (await target.exists()) await target.delete();
    rethrow;
  }
}

List<RowData> documentsForCourse(
  Iterable<RowData> rows,
  String owner,
  String courseId,
) => rows
    .where((r) => r['user_id'] == owner && r['course_id'] == courseId)
    .toList();

const courseKinds = {
  'local_syllabus': 'Đề cương',
  'local_slide': 'Slide',
  'local_reference': 'Tham khảo',
  'local_other': 'Khác',
};

bool personalDocument(RowData row) =>
    row['remote_owner'] == null &&
    (row['resource_kind'] == null ||
        courseKinds.containsKey(row['resource_kind']));

class DocumentStore {
  DocumentStore(
    this.db,
    this.owner, {
    this.directory = getApplicationDocumentsDirectory,
  });
  final Future<Directory> Function() directory;
  final Database db;
  final String owner;

  Future<List<RowData>> list() => db.query(
    'documents_local',
    where: 'user_id = ?',
    whereArgs: [owner],
    orderBy: 'updated_at DESC',
  );
  Future<List<RowData>> courses() => db.query(
    'courses_local',
    columns: ['id', 'name', 'code'],
    where: 'user_id = ?',
    whereArgs: [owner],
    orderBy: 'name',
  );

  Future<void> toggle(RowData row) async {
    await db.update(
      'documents_local',
      {
        'is_saved': row['is_saved'] == 1 ? 0 : 1,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'user_id = ? AND id = ?',
      whereArgs: [owner, row['id']],
    );
  }

  Future<String> add(
    File source,
    String name,
    RowData? course,
    String folder,
    String access, {
    String? kind,
    String? replaceId,
  }) async {
    final id = const Uuid().v4();
    final ext = validateDocument(name, await source.length());
    final root = await directory();
    final relative = 'documents/$id$ext';
    await copyDocument(source, File(p.join(root.path, relative)), name, (
      size,
    ) async {
      await insertResource({
        'resource_kind': kind,
        'id': id,
        'user_id': owner,
        'title': name,
        'doc_type': ext == '.pdf' ? 'pdf' : 'other',
        'course_id': course?['id'],
        'course_name': course?['name'],
        'folder_name': folder.trim().isEmpty ? null : folder.trim(),
        'access_level': access,
        'pending': access == 'private' ? 0 : 1,
        'size_bytes': size,
        'local_path': relative,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, replaceId: replaceId);
    });
    return id;
  }

  Future<void> insertResource(RowData data, {String? replaceId}) =>
      db.transaction((txn) async {
        final row = {...data, 'user_id': owner};
        await prepareResource(txn, row, replaceId);
        await txn.insert('documents_local', row);
      });

  Future<void> addLink(
    String course,
    String kind,
    String title,
    String url, {
    String? replaceId,
  }) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        title.trim().isEmpty) {
      throw const FormatException(
        'Nhập tên và liên kết HTTP hoặc HTTPS hợp lệ.',
      );
    }
    await insertResource({
      'id': const Uuid().v4(),
      'course_id': course,
      'resource_kind': kind,
      'title': title.trim(),
      'file_url': uri.toString(),
      'doc_type': 'link',
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, replaceId: replaceId);
  }

  Future<void> linkResource(
    RowData original,
    String? course,
    String? kind, {
    String? replaceId,
    String? title,
  }) => db.transaction((txn) async {
    final id = original['id'];
    final row = Map<String, Object?>.of(
      (await txn.query(
        'documents_local',
        where: 'user_id=? AND id=?',
        whereArgs: [owner, id],
      )).single,
    );
    if (original['user_id'] != owner ||
        !personalDocument(row) ||
        row['course_id'] != original['course_id'] ||
        row['resource_kind'] != original['resource_kind']) {
      throw const FormatException('Tài liệu đã thay đổi hoặc chỉ đọc.');
    }
    if (course != null &&
        row['course_id'] == course &&
        row['resource_kind'] == kind &&
        title == null) {
      throw const FormatException('Tài liệu đã được liên kết.');
    }
    row['course_id'] = course;
    row['resource_kind'] = kind;
    await prepareResource(txn, row, replaceId);
    await txn.update(
      'documents_local',
      {
        for (final k in ['course_id', 'course_name', 'resource_kind'])
          k: row[k],
        'title': ?title,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'user_id=? AND id=?',
      whereArgs: [owner, id],
    );
  });

  /// Validate and detach the old resource inside the same transaction as the write.
  Future<void> prepareResource(
    Transaction txn,
    RowData row,
    String? replaceId,
  ) async {
    final course = row['course_id'],
        kind = row['resource_kind'],
        id = row['id'];
    if (!personalDocument(row) || row['user_id'] != owner) {
      throw const FormatException('Tài liệu chỉ đọc.');
    }
    if (course == null) {
      row['course_name'] = null;
      row['resource_kind'] = null;
      return;
    }
    final courseRow = (await txn.query(
      'courses_local',
      columns: ['name'],
      where: 'user_id=? AND id=?',
      whereArgs: [owner, course],
    )).single;
    row['course_name'] = courseRow['name'];
    if (replaceId != null) {
      if (replaceId == id ||
          await txn.update(
                'documents_local',
                {'course_id': null, 'course_name': null, 'resource_kind': null},
                where:
                    'user_id=? AND course_id=? AND resource_kind=? AND id=? AND remote_owner IS NULL',
                whereArgs: [owner, course, kind, replaceId],
              ) !=
              1) {
        throw const FormatException('Liên kết đã thay đổi. Vui lòng thử lại.');
      }
    }
    if (kind == 'local_syllabus' &&
        (await txn.query(
          'documents_local',
          columns: ['id'],
          where: 'user_id=? AND course_id=? AND resource_kind=? AND id<>?',
          whereArgs: [owner, course, kind, id],
        )).isNotEmpty) {
      throw const FormatException('Môn đã có đề cương. Hãy xác nhận thay thế.');
    }
    if (row['file_url'] != null &&
        (await txn.query(
          'documents_local',
          columns: ['id'],
          where: 'user_id=? AND course_id=? AND file_url=? AND id<>?',
          whereArgs: [owner, course, row['file_url'], id],
        )).isNotEmpty) {
      throw const FormatException('Đường dẫn đã có trong môn này.');
    }
  }
}
