import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/features/games/domain/entities/game_score.dart';
import 'package:capgo/features/games/domain/repositories/games_repository.dart';
import 'package:capgo/features/games/domain/usecases/games_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGamesRepository extends Mock implements GamesRepository {}

void main() {
  late _MockGamesRepository mockRepo;
  late RecordGameScoreUseCase recordScore;

  setUpAll(() {
    registerFallbackValue(GameType.xo);
  });

  setUp(() {
    mockRepo = _MockGamesRepository();
    recordScore = RecordGameScoreUseCase(mockRepo);
  });

  test('RecordGameScoreUseCase rejects blank playerName with ValidationFailure', () async {
    final res = await recordScore(
      userId: 'u1',
      playerName: '   ',
      gameType: GameType.xo,
      modeOrSize: 'hard',
      durationSeconds: 10,
      movesCount: 4,
      score: 400,
      won: true,
    );

    expect(res.isLeft(), isTrue);
    res.fold(
      (f) => expect(f, isA<ValidationFailure>()),
      (_) => fail('Expected failure'),
    );
  });

  test('GetLeaderboardUseCase sorts slidingPuzzle by fastest duration and XO by highest score', () {
    final now = DateTime(2026, 12, 11);
    final scores = [
      GameScore(
        id: '1',
        userId: 'u1',
        playerName: 'An',
        gameType: GameType.slidingPuzzle,
        modeOrSize: '3x3',
        durationSeconds: 45,
        movesCount: 30,
        score: 700,
        won: true,
        updatedAt: now,
      ),
      GameScore(
        id: '2',
        userId: 'u2',
        playerName: 'Duy',
        gameType: GameType.slidingPuzzle,
        modeOrSize: '3x3',
        durationSeconds: 28,
        movesCount: 22,
        score: 820,
        won: true,
        updatedAt: now,
      ),
      GameScore(
        id: '3',
        userId: 'u1',
        playerName: 'An',
        gameType: GameType.xo,
        modeOrSize: 'medium',
        durationSeconds: 20,
        movesCount: 4,
        score: 300,
        won: true,
        updatedAt: now,
      ),
      GameScore(
        id: '4',
        userId: 'u2',
        playerName: 'Duy',
        gameType: GameType.xo,
        modeOrSize: 'hard',
        durationSeconds: 30,
        movesCount: 5,
        score: 480,
        won: true,
        updatedAt: now,
      ),
    ];

    final puzzleRank = GetLeaderboardUseCase.filterAndSort(
      scores,
      gameType: GameType.slidingPuzzle,
      modeOrSize: '3x3',
    );
    expect(puzzleRank.map((e) => e.playerName).toList(), ['Duy', 'An']);

    final xoRank = GetLeaderboardUseCase.filterAndSort(
      scores,
      gameType: GameType.xo,
    );
    expect(xoRank.map((e) => e.playerName).toList(), ['Duy', 'An']);

    final stats = GetLeaderboardUseCase.computeUserStats(scores, 'u1');
    expect(stats.totalGames, 2);
    expect(stats.xoWins, 1);
    expect(stats.bestPuzzleSeconds3x3, 45);
  });
}
