import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/env_config.dart';
import '../document_store.dart';
import 'records.dart';

class DocumentSync {
  DocumentSync(this.store);
  final DocumentStore store;
  String get owner => store.owner;
  SupabaseClient get api => Supabase.instance.client;
  StorageFileApi get files => api.storage.from('documents');
  void check() {
    if (api.auth.currentUser?.id != owner) throw StateError('Session changed');
  }

  Future<void> revoke(Object id, Object? key) async {
    check();
    await api.from('documents').delete().eq('id', id).eq('user_id', owner);
    if (key != null) await files.remove(['$owner/$id/file']);
  }

  Future<void> send(RowData row, Set<String> scopes) async {
    final id = row['id'] as String;
    final access = row['access_level'] as String;
    final key = row['local_path'] == null ? null : '$owner/$id/file';
    if (access == 'private') {
      await revoke(id, key);
    } else {
      if (!scopes.contains(access)) {
        if (row['published_access'] != null) await revoke(id, key);
        await store.patch(id, {'published_access': null, 'pending': 1});
        return;
      }
      if (key != null) {
        final file = await localFile(row);
        check();
        await files.upload(
          key,
          file,
          fileOptions: const FileOptions(upsert: true),
        );
      }
      check();
      await api.from('documents').upsert({
        'id': id,
        'user_id': owner,
        'file_url': key,
        'file_ext': key == null
            ? null
            : p.extension(row['local_path'] as String).substring(1),
        for (final k in [
          'title',
          'doc_type',
          'course_name',
          'folder_name',
          'size_bytes',
          'access_level',
          'content_text',
          'ocr_latency_ms',
          'updated_at',
        ])
          k: row[k],
        'body_json': row['body_json'] == null
            ? null
            : jsonDecode(row['body_json'] as String),
      });
    }
    check();
    await store.db.update(
      'documents_local',
      {'pending': 0, 'published_access': access == 'private' ? null : access},
      where: 'id=? AND user_id=? AND updated_at=?',
      whereArgs: [id, owner, row['updated_at']],
    );
  }

  Future<void> receive(Map<String, dynamic> remote) async {
    final author = remote['user_id'];
    final id = 'received:$owner:${remote['id']}';
    final previous = await store.find(id);
    if (previous != null && previous['updated_at'] == remote['updated_at']) {
      if (previous['local_path'] == null) return;
      try {
        await localFile(previous);
        return;
      } on FormatException {
        /* Redownload a missing copy. */
      }
    }
    String? relative;
    if (remote['file_url'] != null) {
      final key = "$author/${remote['id']}/file";
      if (remote['file_url'] != key ||
          remote['size_bytes'] is! int ||
          remote['size_bytes'] > maxBytes) {
        return;
      }
      final ext = validateDocument(
        "file.${remote['file_ext']}",
        remote['size_bytes'],
      );
      final data = await files.download(key);
      if (data.length != remote['size_bytes']) {
        throw const FormatException('Dung lượng file không khớp.');
      }
      relative = 'documents/${newId()}$ext';
      final file = File(
        p.join((await getApplicationDocumentsDirectory()).path, relative),
      );
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data, flush: true);
    }
    check();
    final RowData row = {
      'id': id,
      'user_id': owner,
      'remote_owner': author,
      'local_path': relative,
      'body_json': remote['body_json'] == null
          ? null
          : jsonEncode(remote['body_json']),
      for (final k in [
        'title',
        'doc_type',
        'course_name',
        'folder_name',
        'size_bytes',
        'access_level',
        'content_text',
        'ocr_latency_ms',
        'updated_at',
      ])
        k: remote[k],
    };
    if (previous == null) {
      await store.db.insert('documents_local', row);
    } else {
      await store.patch(id, row);
      await cleanup(previous);
    }
  }

  Future<void> cleanup(RowData row) async {
    if (row['local_path'] == null) return;
    try {
      await (await localFile(row)).delete();
    } on FormatException {
      return;
    }
  }

  Future<bool> run() async {
    if (!EnvConfig.isSupabaseConfigured || api.auth.currentUser?.id != owner) {
      return false;
    }
    final revoked = await store.db.query(
      'document_revocations',
      where: 'user_id=?',
      whereArgs: [owner],
    );
    for (final entry in revoked) {
      await revoke(entry['document_id']!, entry['object_key']);
      await store.db.delete(
        'document_revocations',
        where: 'user_id=? and document_id=?',
        whereArgs: [owner, entry['document_id']],
      );
    }
    final rows = await store.list();
    final grants = await api
        .from('document_audience')
        .select('scope')
        .eq('owner_id', owner);
    final scopes = grants.map((r) => r['scope'] as String).toSet();
    bool ok = true;
    for (final row in rows.where((r) => r['remote_owner'] == null)) {
      if (row['pending'] == 1 ||
          row['published_access'] != null &&
              !scopes.contains(row['published_access'])) {
        try {
          await send(row, scopes);
        } catch (_) {
          ok = false;
        }
      }
    }
    final received = <String>{};
    for (int start = 0; ; start += 100) {
      check();
      final batch = await api
          .from('documents')
          .select()
          .neq('user_id', owner)
          .inFilter('access_level', ['friends', 'class'])
          .order('id')
          .range(start, start + 99);
      for (final item in batch) {
        received.add("received:$owner:${item['id']}");
        try {
          await receive(item);
        } catch (_) {
          ok = false;
        }
      }
      if (batch.length < 100) break;
    }
    check();
    for (final cached in rows.where(
      (r) => r['remote_owner'] != null && !received.contains(r['id']),
    )) {
      await store.db.delete(
        'documents_local',
        where: 'user_id=? AND id=?',
        whereArgs: [owner, cached['id']],
      );
      await cleanup(cached);
    }
    return ok;
  }
}
