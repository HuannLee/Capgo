import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/call_entities.dart';

abstract class CallLocalDataSource {
  Future<void> insertSession(CallSessionEntity session);
  Future<void> updateSession(CallSessionEntity session);
  Future<CallSessionEntity?> getSessionById(String sessionId);
  Future<List<CallSessionEntity>> getHistory(String conversationId);
}

class CallLocalDataSourceImpl implements CallLocalDataSource {
  final AppDatabase _db;
  CallLocalDataSourceImpl(this._db);

  Map<String, dynamic> _toRow(CallSessionEntity s) {
    return {
      'id': s.id,
      'conversation_id': s.conversationId,
      'conversation_title': s.conversationTitle,
      'initiator_id': s.initiatorId,
      'status': s.status,
      'participant_ids_json': jsonEncode(s.participantIds),
      'started_at': s.startedAt.toUtc().toIso8601String(),
      'ended_at': s.endedAt?.toUtc().toIso8601String(),
      'duration_seconds': s.durationSeconds,
      'quality_rating': s.qualityRating,
      'rating_feedback': s.ratingFeedback,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  CallSessionEntity _fromRow(Map<String, dynamic> row) {
    final rawParticipants = row['participant_ids_json'] as String? ?? '[]';
    final decoded = jsonDecode(rawParticipants) as List<dynamic>;
    final endedAtRaw = row['ended_at'] as String?;

    return CallSessionEntity(
      id: row['id'] as String,
      conversationId: row['conversation_id'] as String,
      conversationTitle: row['conversation_title'] as String? ?? 'Cuộc gọi nhóm',
      initiatorId: row['initiator_id'] as String,
      status: row['status'] as String,
      participantIds: decoded.map((e) => e.toString()).toList(),
      startedAt: DateTime.parse(row['started_at'] as String).toLocal(),
      endedAt: endedAtRaw != null ? DateTime.parse(endedAtRaw).toLocal() : null,
      durationSeconds: row['duration_seconds'] as int? ?? 0,
      qualityRating: row['quality_rating'] as int?,
      ratingFeedback: row['rating_feedback'] as String?,
    );
  }

  @override
  Future<void> insertSession(CallSessionEntity session) async {
    try {
      final db = await _db.database;
      await db.insert(
        'call_sessions_local',
        _toRow(session),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      throw CacheException('Không thể lưu phiên cuộc gọi: $e');
    }
  }

  @override
  Future<void> updateSession(CallSessionEntity session) async {
    try {
      final db = await _db.database;
      await db.update(
        'call_sessions_local',
        _toRow(session),
        where: 'id = ?',
        whereArgs: [session.id],
      );
    } catch (e) {
      throw CacheException('Không thể cập nhật phiên cuộc gọi: $e');
    }
  }

  @override
  Future<CallSessionEntity?> getSessionById(String sessionId) async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        'call_sessions_local',
        where: 'id = ?',
        whereArgs: [sessionId],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return _fromRow(rows.first);
    } catch (e) {
      throw CacheException('Không thể đọc phiên cuộc gọi: $e');
    }
  }

  @override
  Future<List<CallSessionEntity>> getHistory(String conversationId) async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        'call_sessions_local',
        where: 'conversation_id = ?',
        whereArgs: [conversationId],
        orderBy: 'started_at DESC',
      );
      return rows.map(_fromRow).toList();
    } catch (e) {
      throw CacheException('Không thể đọc lịch sử cuộc gọi: $e');
    }
  }
}
