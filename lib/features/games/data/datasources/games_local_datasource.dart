import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/game_score.dart';

abstract class GamesLocalDataSource {
  Future<void> seedDemoIfNeeded({
    required String userId,
    String? userEmail,
    String? displayName,
  });

  Future<List<GameScore>> getScores();

  Future<void> saveScore(GameScore score);

  Future<void> cacheRemoteScores(List<GameScore> scores);
}

class GamesLocalDataSourceImpl implements GamesLocalDataSource {
  final AppDatabase _appDatabase;
  final Uuid _uuid = const Uuid();

  GamesLocalDataSourceImpl(this._appDatabase);

  @override
  Future<void> seedDemoIfNeeded({
    required String userId,
    String? userEmail,
    String? displayName,
  }) async {
    final isDemo = userId == 'demo-user-01' ||
        userEmail?.trim().toLowerCase() == 'demo@vku.udn.vn';
    if (!isDemo) return;

    final db = await _appDatabase.database;
    final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM game_scores_local'),
        ) ??
        0;
    if (count > 0) return;

    final now = DateTime.now();
    final me = (displayName?.trim().isNotEmpty ?? false)
        ? displayName!.trim()
        : 'Nguyễn An';

    final demoRows = [
      GameScore(
        id: _uuid.v4(),
        userId: userId,
        playerName: me,
        gameType: GameType.slidingPuzzle,
        modeOrSize: '3x3',
        durationSeconds: 38,
        movesCount: 27,
        score: 767,
        won: true,
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      GameScore(
        id: _uuid.v4(),
        userId: 'seed-peer-1',
        playerName: 'Quang Duy',
        gameType: GameType.slidingPuzzle,
        modeOrSize: '3x3',
        durationSeconds: 32,
        movesCount: 24,
        score: 800,
        won: true,
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
      GameScore(
        id: _uuid.v4(),
        userId: 'seed-peer-2',
        playerName: 'Minh Khôi',
        gameType: GameType.slidingPuzzle,
        modeOrSize: '4x4',
        durationSeconds: 94,
        movesCount: 68,
        score: 1920,
        won: true,
        updatedAt: now.subtract(const Duration(hours: 4)),
      ),
      GameScore(
        id: _uuid.v4(),
        userId: userId,
        playerName: me,
        gameType: GameType.xo,
        modeOrSize: 'medium',
        durationSeconds: 24,
        movesCount: 4,
        score: 296,
        won: true,
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),
      GameScore(
        id: _uuid.v4(),
        userId: 'seed-peer-1',
        playerName: 'Quang Duy',
        gameType: GameType.xo,
        modeOrSize: 'hard',
        durationSeconds: 40,
        movesCount: 5,
        score: 470,
        won: true,
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
    ];

    for (final s in demoRows) {
      await saveScore(s);
    }
  }

  @override
  Future<List<GameScore>> getScores() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'game_scores_local',
      orderBy: 'updated_at DESC',
    );
    return rows.map(_mapRow).toList();
  }

  @override
  Future<void> saveScore(GameScore score) async {
    final db = await _appDatabase.database;
    await db.insert(
      'game_scores_local',
      _toRow(score),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> cacheRemoteScores(List<GameScore> scores) async {
    if (scores.isEmpty) return;
    final db = await _appDatabase.database;
    final batch = db.batch();
    for (final s in scores) {
      batch.insert(
        'game_scores_local',
        _toRow(s),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Map<String, Object?> _toRow(GameScore s) => {
        'id': s.id,
        'user_id': s.userId,
        'player_name': s.playerName,
        'game_type': s.gameType.storageValue,
        'mode_or_size': s.modeOrSize,
        'duration_seconds': s.durationSeconds,
        'moves_count': s.movesCount,
        'score': s.score,
        'won': s.won ? 1 : 0,
        'updated_at': s.updatedAt.toUtc().toIso8601String(),
      };

  GameScore _mapRow(Map<String, Object?> row) {
    return GameScore(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      playerName: row['player_name'] as String,
      gameType: GameType.fromStorage(row['game_type']),
      modeOrSize: row['mode_or_size'] as String,
      durationSeconds: (row['duration_seconds'] as num).toInt(),
      movesCount: (row['moves_count'] as num).toInt(),
      score: (row['score'] as num).toInt(),
      won: (row['won'] as num? ?? 1) == 1,
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }
}
