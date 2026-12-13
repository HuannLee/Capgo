import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../domain/entities/call_entities.dart';
import '../../domain/repositories/call_repository.dart';
import '../datasources/call_local_datasource.dart';

class CallRepositoryImpl implements CallRepository {
  final CallLocalDataSource _local;
  final SyncEngine _syncEngine;
  final Uuid _uuid = const Uuid();

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  CallRepositoryImpl({
    required CallLocalDataSource local,
    required SyncEngine syncEngine,
  })  : _local = local,
        _syncEngine = syncEngine;

  Map<String, dynamic> _toSyncPayload(CallSessionEntity s) {
    final validParticipantUuids =
        s.participantIds.where((id) => _uuidRegex.hasMatch(id)).toList();
    return {
      'id': s.id,
      'conversation_id': s.conversationId,
      'initiator_id': s.initiatorId,
      'status': s.status,
      'participant_ids': validParticipantUuids,
      'started_at': s.startedAt.toUtc().toIso8601String(),
      'ended_at': s.endedAt?.toUtc().toIso8601String(),
      'duration_seconds': s.durationSeconds,
      'quality_rating': s.qualityRating,
    };
  }

  @override
  Future<Either<Failure, CallSessionEntity>> startCall({
    required String conversationId,
    required String conversationTitle,
    required String initiatorId,
    required List<String> participantIds,
  }) async {
    try {
      final session = CallSessionEntity(
        id: _uuid.v4(),
        conversationId: conversationId,
        conversationTitle: conversationTitle,
        initiatorId: initiatorId,
        status: 'active',
        participantIds: participantIds,
        startedAt: DateTime.now(),
      );
      await _local.insertSession(session);
      if (_uuidRegex.hasMatch(conversationId) &&
          _uuidRegex.hasMatch(initiatorId)) {
        await _syncEngine.enqueue(
          tableName: 'call_sessions',
          recordId: session.id,
          operation: SyncOperation.upsert,
          payload: _toSyncPayload(session),
        );
      }
      return Right(session);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Không thể bắt đầu cuộc gọi: $e'));
    }
  }

  @override
  Future<Either<Failure, CallSessionEntity>> endCall({
    required String sessionId,
    required int durationSeconds,
    required List<String> participantIds,
  }) async {
    try {
      final existing = await _local.getSessionById(sessionId);
      if (existing == null) {
        return const Left(
          CacheFailure('Không tìm thấy phiên cuộc gọi trong dữ liệu cục bộ.'),
        );
      }
      final updated = existing.copyWith(
        status: 'ended',
        endedAt: DateTime.now(),
        durationSeconds: durationSeconds,
        participantIds: participantIds,
      );
      await _local.updateSession(updated);
      if (_uuidRegex.hasMatch(updated.conversationId) &&
          _uuidRegex.hasMatch(updated.initiatorId)) {
        await _syncEngine.enqueue(
          tableName: 'call_sessions',
          recordId: updated.id,
          operation: SyncOperation.upsert,
          payload: _toSyncPayload(updated),
        );
      }
      return Right(updated);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Không thể kết thúc cuộc gọi: $e'));
    }
  }

  @override
  Future<Either<Failure, CallSessionEntity>> rateCall({
    required String sessionId,
    required int rating,
    String? feedback,
  }) async {
    try {
      final existing = await _local.getSessionById(sessionId);
      if (existing == null) {
        return const Left(
          CacheFailure('Không tìm thấy phiên cuộc gọi để lưu đánh giá.'),
        );
      }
      final updated = existing.copyWith(
        qualityRating: rating,
        ratingFeedback: feedback,
      );
      await _local.updateSession(updated);
      if (_uuidRegex.hasMatch(updated.conversationId) &&
          _uuidRegex.hasMatch(updated.initiatorId)) {
        await _syncEngine.enqueue(
          tableName: 'call_sessions',
          recordId: updated.id,
          operation: SyncOperation.upsert,
          payload: _toSyncPayload(updated),
        );
      }
      return Right(updated);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Không thể lưu đánh giá cuộc gọi: $e'));
    }
  }

  @override
  Future<Either<Failure, List<CallSessionEntity>>> getCallHistory(
    String conversationId,
  ) async {
    try {
      final list = await _local.getHistory(conversationId);
      return Right(list);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Không thể tải lịch sử cuộc gọi: $e'));
    }
  }
}
