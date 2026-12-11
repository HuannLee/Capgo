import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../domain/entities/game_score.dart';
import '../../domain/repositories/games_repository.dart';
import '../datasources/games_local_datasource.dart';
import '../datasources/games_remote_datasource.dart';

class GamesRepositoryImpl implements GamesRepository {
  final GamesLocalDataSource _local;
  final GamesRemoteDataSource _remote;
  final NetworkInfo _networkInfo;
  final SyncEngine _syncEngine;
  final Uuid _uuid = const Uuid();

  GamesRepositoryImpl({
    required GamesLocalDataSource local,
    required GamesRemoteDataSource remote,
    required NetworkInfo networkInfo,
    required SyncEngine syncEngine,
  })  : _local = local,
        _remote = remote,
        _networkInfo = networkInfo,
        _syncEngine = syncEngine;

  @override
  Future<Either<Failure, List<GameScore>>> loadScores({
    required String userId,
    String? userEmail,
    String? displayName,
  }) async {
    try {
      await _local.seedDemoIfNeeded(
        userId: userId,
        userEmail: userEmail,
        displayName: displayName,
      );

      final localScores = await _local.getScores();
      final byId = <String, GameScore>{
        for (final s in localScores) s.id: s,
      };

      if (await _networkInfo.isConnected) {
        final remoteScores = await _remote.fetchLeaderboard();
        if (remoteScores.isNotEmpty) {
          await _local.cacheRemoteScores(remoteScores);
          for (final rs in remoteScores) {
            final existing = byId[rs.id];
            if (existing == null || rs.updatedAt.isAfter(existing.updatedAt)) {
              byId[rs.id] = rs;
            }
          }
        }
      }

      final merged = byId.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return right(merged);
    } on Exception {
      return left(const CacheFailure('Không thể tải bảng xếp hạng trò chơi.'));
    }
  }

  @override
  Future<Either<Failure, GameScore>> recordScore({
    required String userId,
    required String playerName,
    required GameType gameType,
    required String modeOrSize,
    required int durationSeconds,
    required int movesCount,
    required int score,
    required bool won,
  }) async {
    try {
      final now = DateTime.now();
      final entry = GameScore(
        id: _uuid.v4(),
        userId: userId,
        playerName: playerName,
        gameType: gameType,
        modeOrSize: modeOrSize,
        durationSeconds: durationSeconds,
        movesCount: movesCount,
        score: score,
        won: won,
        updatedAt: now,
      );

      await _local.saveScore(entry);
      final payload = {
        'id': entry.id,
        'user_id': entry.userId,
        'player_name': entry.playerName,
        'game_type': entry.gameType.storageValue,
        'mode_or_size': entry.modeOrSize,
        'duration_seconds': entry.durationSeconds,
        'moves_count': entry.movesCount,
        'score': entry.score,
        'won': entry.won,
        'updated_at': entry.updatedAt.toUtc().toIso8601String(),
      };
      var syncedDirectly = false;
      if (await _networkInfo.isConnected) {
        try {
          await _remote.upsertScore(entry);
          syncedDirectly = true;
        } catch (_) {}
      }
      if (!syncedDirectly) {
        await _syncEngine.enqueue(
          tableName: 'game_scores',
          recordId: entry.id,
          operation: SyncOperation.upsert,
          payload: payload,
        );
      }

      return right(entry);
    } on Exception {
      return left(const CacheFailure('Không thể lưu kết quả trò chơi.'));
    }
  }
}
