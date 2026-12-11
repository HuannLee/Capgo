import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:fpdart/fpdart.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/failures.dart';
import '../../../core/sync/sync_engine.dart';
import '../domain/schedule_event.dart';

class SqliteScheduleRepository implements ScheduleRepository {
  SqliteScheduleRepository(this._appDatabase, this._syncEngine);

  static const _table = 'schedule_events_local';
  static const _remoteTable = 'schedule_events';
  static const _ownerFilter = 'id = ? AND user_id = ?';
  final AppDatabase _appDatabase;
  final SyncEngine _syncEngine;

  Future<Database> _open() async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      final columns = await txn.rawQuery('PRAGMA table_info($_table)');
      if (!columns.any((column) => column['name'] == 'end_time')) {
        await txn.execute('ALTER TABLE $_table ADD COLUMN end_time TEXT');
      }
      if (!columns.any((column) => column['name'] == 'remind_minutes_before')) {
        await txn.execute(
          'ALTER TABLE $_table ADD COLUMN remind_minutes_before INTEGER NOT NULL DEFAULT 0',
        );
      }
      if (!columns.any((column) => column['name'] == 'icon_name')) {
        await txn.execute(
          "ALTER TABLE $_table ADD COLUMN icon_name TEXT NOT NULL DEFAULT 'calendar'",
        );
      }
    });
    return db;
  }

  @override
  Future<Either<Failure, List<ScheduleEvent>>> list(String userId) async {
    try {
      final db = await _open();
      final rows = await db.query(
        _table,
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      final events = rows.map((row) {
        final end = row['end_time'] as String?;
        return ScheduleEvent(
          id: row['id'] as String,
          title: row['title'] as String,
          start: DateTime.parse(row['start_time'] as String).toLocal(),
          end: end == null ? null : DateTime.parse(end).toLocal(),
          repeat: ScheduleRepeat.fromStorage(row['repeat_rule']),
          reminder: ScheduleReminder.fromStorage(row['remind_minutes_before']),
          metadata: ScheduleEventMetadata(
            notes: row['notes'] as String? ?? '',
            colorHex: row['color_hex'] as String,
            iconName:
                row['icon_name'] as String? ??
                const ScheduleEventMetadata().iconName,
          ),
        );
      }).toList()..sort((a, b) => a.start.compareTo(b.start));
      return right(events);
    } on Exception {
      return left(const CacheFailure('Không thể tải lịch học.'));
    }
  }

  @override
  Future<Either<Failure, ScheduleEvent>> add({
    required String userId,
    required String title,
    required DateTime start,
    required DateTime end,
    ScheduleRepeat repeat = ScheduleRepeat.none,
    ScheduleReminder reminder = ScheduleReminder.off,
    ScheduleEventMetadata metadata = const ScheduleEventMetadata(),
  }) => _save(
    userId: userId,
    title: title,
    start: start,
    end: end,
    repeat: repeat,
    reminder: reminder,
    metadata: metadata,
  );

  @override
  Future<Either<Failure, ScheduleEvent>> update({
    required String userId,
    required String eventId,
    required String title,
    required DateTime start,
    required DateTime end,
    ScheduleRepeat repeat = ScheduleRepeat.none,
    ScheduleReminder reminder = ScheduleReminder.off,
    ScheduleEventMetadata metadata = const ScheduleEventMetadata(),
  }) => _save(
    userId: userId,
    eventId: eventId,
    title: title,
    start: start,
    end: end,
    repeat: repeat,
    reminder: reminder,
    metadata: metadata,
  );

  Future<Either<Failure, ScheduleEvent>> _save({
    required String userId,
    String? eventId,
    required String title,
    required DateTime start,
    required DateTime end,
    required ScheduleRepeat repeat,
    required ScheduleReminder reminder,
    required ScheduleEventMetadata metadata,
  }) async {
    final id = eventId ?? const Uuid().v4();
    final updatedAt = DateTime.now().toUtc().toIso8601String();
    final changes = {
      'title': title,
      'notes': metadata.notes.isEmpty ? null : metadata.notes,
      'color_hex': metadata.colorHex,
      'icon_name': metadata.iconName,
      'start_time': start.toUtc().toIso8601String(),
      'end_time': end.toUtc().toIso8601String(),
      'repeat_rule': repeat.storageValue,
      'remind_minutes_before': reminder.minutes,
      'updated_at': updatedAt,
    };
    try {
      final db = await _open();
      final saved = await db.transaction((txn) async {
        final Map<String, Object?> payload;
        if (eventId == null) {
          payload = {'id': id, 'user_id': userId, ...changes};
          await txn.insert(_table, payload);
        } else {
          final args = [id, userId];
          final rows = await txn.query(
            _table,
            where: _ownerFilter,
            whereArgs: args,
          );
          if (rows.isEmpty) return false;
          final updated = await txn.update(
            _table,
            changes,
            where: _ownerFilter,
            whereArgs: args,
          );
          if (updated != 1) return false;
          payload = {...rows.single, ...changes};
        }
        // Persist the sync entry in the same transaction as the event.
        await _enqueue(txn, id, SyncOperation.upsert, payload, updatedAt);
        return true;
      });
      if (!saved) {
        return left(
          const CacheFailure('Không tìm thấy sự kiện trong lịch của bạn.'),
        );
      }
    } on Exception {
      return left(
        const CacheFailure('Không thể lưu sự kiện. Vui lòng thử lại.'),
      );
    }
    _flushQueue();
    return right(
      ScheduleEvent(
        id: id,
        title: title,
        start: start,
        end: end,
        repeat: repeat,
        reminder: reminder,
        metadata: metadata,
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> delete({
    required String userId,
    required String eventId,
  }) async {
    try {
      final db = await _appDatabase.database;
      final deleted = await db.transaction((txn) async {
        final count = await txn.delete(
          _table,
          where: _ownerFilter,
          whereArgs: [eventId, userId],
        );
        if (count == 0) return false;

        // Supersede pending writes so a retry cannot recreate the event.
        await txn.delete(
          'local_sync_queue',
          where:
              "table_name = ? AND record_id = ? AND operation = 'UPSERT' AND synced = 0",
          whereArgs: [_remoteTable, eventId],
        );
        await _enqueue(txn, eventId, SyncOperation.delete, {
          'id': eventId,
          'user_id': userId,
        }, DateTime.now().toUtc().toIso8601String());
        return true;
      });
      if (!deleted) {
        return left(
          const CacheFailure('Không tìm thấy sự kiện trong lịch của bạn.'),
        );
      }
    } on Exception {
      return left(
        const CacheFailure('Không thể xóa sự kiện. Vui lòng thử lại.'),
      );
    }
    _flushQueue();
    return right(unit);
  }

  Future<void> _enqueue(
    Transaction txn,
    String eventId,
    SyncOperation operation,
    Map<String, Object?> payload,
    String updatedAt,
  ) async {
    await txn.insert('local_sync_queue', {
      'id': const Uuid().v4(),
      'table_name': _remoteTable,
      'record_id': eventId,
      'operation': operation.name.toUpperCase(),
      'payload_json': jsonEncode(payload),
      'updated_at': updatedAt,
    });
  }

  void _flushQueue() {
    unawaited(
      _syncEngine.flushQueue().catchError((Object error, StackTrace stack) {
        developer.log(
          'Không thể đồng bộ lịch học.',
          error: error,
          stackTrace: stack,
        );
      }),
    );
  }
}
