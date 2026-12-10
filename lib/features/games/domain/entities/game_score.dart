import 'package:equatable/equatable.dart';

enum GameType {
  xo,
  slidingPuzzle;

  String get storageValue => switch (this) {
        GameType.xo => 'xo',
        GameType.slidingPuzzle => 'sliding_puzzle',
      };

  static GameType fromStorage(Object? raw) {
    if (raw == 'xo') return GameType.xo;
    return GameType.slidingPuzzle;
  }
}

class GameScore extends Equatable {
  final String id;
  final String userId;
  final String playerName;
  final GameType gameType;
  final String modeOrSize;
  final int durationSeconds;
  final int movesCount;
  final int score;
  final bool won;
  final DateTime updatedAt;

  const GameScore({
    required this.id,
    required this.userId,
    required this.playerName,
    required this.gameType,
    required this.modeOrSize,
    required this.durationSeconds,
    required this.movesCount,
    required this.score,
    required this.won,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        playerName,
        gameType,
        modeOrSize,
        durationSeconds,
        movesCount,
        score,
        won,
        updatedAt,
      ];
}

class GamesOverviewStats extends Equatable {
  final int totalGames;
  final int xoWins;
  final int puzzleCompletions;
  final int? bestPuzzleSeconds3x3;
  final int? bestPuzzleSeconds4x4;
  final int? bestPuzzleSeconds5x5;

  const GamesOverviewStats({
    this.totalGames = 0,
    this.xoWins = 0,
    this.puzzleCompletions = 0,
    this.bestPuzzleSeconds3x3,
    this.bestPuzzleSeconds4x4,
    this.bestPuzzleSeconds5x5,
  });

  @override
  List<Object?> get props => [
        totalGames,
        xoWins,
        puzzleCompletions,
        bestPuzzleSeconds3x3,
        bestPuzzleSeconds4x4,
        bestPuzzleSeconds5x5,
      ];
}
