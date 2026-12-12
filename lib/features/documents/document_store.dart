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

class DocumentStore {
  DocumentStore(this.db, this.owner);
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
    String access,
  ) async {
    final id = const Uuid().v4();
    final ext = validateDocument(name, await source.length());
    final root = await getApplicationDocumentsDirectory();
    final relative = 'documents/$id$ext';
    await copyDocument(source, File(p.join(root.path, relative)), name, (
      size,
    ) async {
      await db.insert('documents_local', {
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
      });
    });
    return id;
  }
}
