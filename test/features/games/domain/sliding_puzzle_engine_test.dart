import 'dart:math' as math;

import 'package:capgo/features/games/domain/engines/sliding_puzzle_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SlidingPuzzleEngine', () {
    test('isSolvable distinguishes classic solvable and unsolvable 3x3 & 4x4 boards', () {
      expect(
        SlidingPuzzleEngine.isSolvable(SlidingPuzzleEngine.solvedBoard(3), 3),
        isTrue,
      );
      // 3x3 with single inversion [1,2,3,4,5,6,8,7,0] is unsolvable
      expect(
        SlidingPuzzleEngine.isSolvable([1, 2, 3, 4, 5, 6, 8, 7, 0], 3),
        isFalse,
      );

      expect(
        SlidingPuzzleEngine.isSolvable(SlidingPuzzleEngine.solvedBoard(4), 4),
        isTrue,
      );
      // Classic Sam Loyd 14-15 swap on 4x4 is unsolvable
      expect(
        SlidingPuzzleEngine.isSolvable([
          1, 2, 3, 4,
          5, 6, 7, 8,
          9, 10, 11, 12,
          13, 15, 14, 0,
        ], 4),
        isFalse,
      );
    });

    test('generateSolvableBoard always produces non-solved solvable boards for 3x3, 4x4, 5x5', () {
      final rng = math.Random(123);
      for (final size in [3, 4, 5]) {
        for (var i = 0; i < 10; i++) {
          final board = SlidingPuzzleEngine.generateSolvableBoard(size, random: rng);
          expect(board.length, size * size);
          expect(SlidingPuzzleEngine.isSolved(board), isFalse);
          expect(SlidingPuzzleEngine.isSolvable(board, size), isTrue);
        }
      }
    });

    test('moveTile slides adjacent tile into blank and completes solved state', () {
      final almostSolved = [1, 2, 3, 4, 5, 6, 7, 0, 8];
      expect(SlidingPuzzleEngine.canMove(almostSolved, 3, 0), isFalse);
      expect(SlidingPuzzleEngine.canMove(almostSolved, 3, 8), isTrue);

      final solved = SlidingPuzzleEngine.moveTile(almostSolved, 3, 8);
      expect(SlidingPuzzleEngine.isSolved(solved), isTrue);
    });
  });
}
