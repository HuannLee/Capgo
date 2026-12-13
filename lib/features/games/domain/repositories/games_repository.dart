import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/game_score.dart';

abstract class GamesRepository {
  Future<Either<Failure, List<GameScore>>> loadScores({
    required String userId,
    String? userEmail,
    String? displayName,
  });

  Future<Either<Failure, GameScore>> recordScore({
    required String userId,
    required String playerName,
    required GameType gameType,
    required String modeOrSize,
    required int durationSeconds,
    required int movesCount,
    required int score,
    required bool won,
  });
}
