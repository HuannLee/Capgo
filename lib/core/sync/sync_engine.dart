import 'dart:async';
import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../constants/env_config.dart';
import '../database/app_database.dart';
import '../network/network_info.dart';

enum SyncOperation { upsert, delete }

/// Engine đồng bộ Offline-First theo chiến lược Last-Write-Wins (LWW).
class SyncEngine {
  final AppDatabase _db;
  final NetworkInfo _networkInfo;
  final Uuid _uuid = const Uuid();
  StreamSubscription<bool>? _connectivitySub;

  SyncEngine(this._db, this._networkInfo);

  void startListening() {
    _connectivitySub?.cancel();
    _connectivitySub = _networkInfo.onStatusChange.listen((connected) {
      if (connected) {
        flushQueue();
      }
    });
  }

  Future<void> enqueue({
    required String tableName,
    required String recordId,
    required SyncOperation operation,
    required Map<String, dynamic> payload,
  }) async {
    final db = await _db.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await db.insert(
      'local_sync_queue',
      {
        'id': _uuid.v4(),
        'table_name': tableName,
        'record_id': recordId,
        'operation': operation == SyncOperation.upsert ? 'UPSERT' : 'DELETE',
        'payload_json': jsonEncode({...payload, 'updated_at': nowIso}),
        'updated_at': nowIso,
        'synced': 0,
        'retry_count': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    if (await _networkInfo.isConnected) {
      await flushQueue();
    }
  }

  Future<int> getPendingCount() async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM local_sync_queue WHERE synced = 0',
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<void> flushQueue() async {
    if (!EnvConfig.isSupabaseConfigured) return;
    if (!await _networkInfo.isConnected) return;

    final db = await _db.database;
    final pending = await db.query(
      'local_sync_queue',
      where: 'synced = 0',
      orderBy: 'updated_at ASC',
    );
    if (pending.isEmpty) return;

    final client = Supabase.instance.client;
    if (client.auth.currentUser == null) return;

    for (final item in pending) {
      final id = item['id'] as String;
      final table = item['table_name'] as String;
      final recordId = item['record_id'] as String;
      final op = item['operation'] as String;
      final payload =
          jsonDecode(item['payload_json'] as String) as Map<String, dynamic>;

      try {
        if (op == 'UPSERT') {
          await client.from(table).upsert(payload);
        } else {
          await client.from(table).delete().eq('id', recordId);
        }
        await db.update(
          'local_sync_queue',
          {'synced': 1},
          where: 'id = ?',
          whereArgs: [id],
        );
      } catch (_) {
        final retries = (item['retry_count'] as int? ?? 0) + 1;
        await db.update(
          'local_sync_queue',
          {'retry_count': retries},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }
  }

  void dispose() {
    _connectivitySub?.cancel();
  }
}
