import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/game_score.dart';
import '../repositories/games_repository.dart';

class GetLeaderboardUseCase {
  final GamesRepository _repository;
  const GetLeaderboardUseCase(this._repository);

  Future<Either<Failure, List<GameScore>>> call({
    required String userId,
    String? userEmail,
    String? displayName,
  }) =>
      _repository.loadScores(
        userId: userId,
        userEmail: userEmail,
        displayName: displayName,
      );

  static List<GameScore> filterAndSort(
    List<GameScore> allScores, {
    required GameType gameType,
    String? modeOrSize,
  }) {
    final filtered = allScores.where((s) {
      if (s.gameType != gameType) return false;
      if (modeOrSize != null &&
          modeOrSize.isNotEmpty &&
          modeOrSize != 'all' &&
          s.modeOrSize != modeOrSize) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      if (gameType == GameType.slidingPuzzle) {
        final byDuration = a.durationSeconds.compareTo(b.durationSeconds);
        if (byDuration != 0) return byDuration;
        final byMoves = a.movesCount.compareTo(b.movesCount);
        if (byMoves != 0) return byMoves;
        return b.score.compareTo(a.score);
      }
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return a.durationSeconds.compareTo(b.durationSeconds);
    });

    return filtered;
  }

  static GamesOverviewStats computeUserStats(
    List<GameScore> allScores,
    String? userId,
  ) {
    if (userId == null) return const GamesOverviewStats();
    final mine = allScores.where((s) => s.userId == userId).toList();
    final xoWins =
        mine.where((s) => s.gameType == GameType.xo && s.won).length;
    final puzzleWins = mine
        .where((s) => s.gameType == GameType.slidingPuzzle && s.won)
        .toList();

    int? bestFor(String sizeKey) {
      final matches = puzzleWins.where((s) => s.modeOrSize == sizeKey).toList();
      if (matches.isEmpty) return null;
      matches.sort((a, b) => a.durationSeconds.compareTo(b.durationSeconds));
      return matches.first.durationSeconds;
    }

    return GamesOverviewStats(
      totalGames: mine.length,
      xoWins: xoWins,
      puzzleCompletions: puzzleWins.length,
      bestPuzzleSeconds3x3: bestFor('3x3'),
      bestPuzzleSeconds4x4: bestFor('4x4'),
      bestPuzzleSeconds5x5: bestFor('5x5'),
    );
  }
}

class RecordGameScoreUseCase {
  final GamesRepository _repository;
  const RecordGameScoreUseCase(this._repository);

  Future<Either<Failure, GameScore>> call({
    required String userId,
    required String playerName,
    required GameType gameType,
    required String modeOrSize,
    required int durationSeconds,
    required int movesCount,
    required int score,
    required bool won,
  }) async {
    final cleanName = playerName.trim();
    if (cleanName.isEmpty) {
      return left(
        const ValidationFailure('Tên người chơi không được để trống.'),
      );
    }
    if (durationSeconds < 0 || movesCount < 0 || score < 0) {
      return left(
        const ValidationFailure('Thông số điểm số không hợp lệ.'),
      );
    }
    return _repository.recordScore(
      userId: userId,
      playerName: cleanName,
      gameType: gameType,
      modeOrSize: modeOrSize,
      durationSeconds: durationSeconds,
      movesCount: movesCount,
      score: score,
      won: won,
    );
  }
}
