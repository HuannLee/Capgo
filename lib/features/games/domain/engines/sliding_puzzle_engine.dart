import 'dart:math' as math;

abstract final class SlidingPuzzleEngine {
  static List<int> solvedBoard(int size) {
    assert(size >= 3 && size <= 5);
    final total = size * size;
    return [
      for (var i = 1; i < total; i++) i,
      0,
    ];
  }

  static bool isSolved(List<int> tiles) {
    if (tiles.isEmpty) return false;
    final total = tiles.length;
    for (var i = 0; i < total - 1; i++) {
      if (tiles[i] != i + 1) return false;
    }
    return tiles.last == 0;
  }

  static int countInversions(List<int> tiles) {
    var inversions = 0;
    for (var i = 0; i < tiles.length; i++) {
      final a = tiles[i];
      if (a == 0) continue;
      for (var j = i + 1; j < tiles.length; j++) {
        final b = tiles[j];
        if (b != 0 && a > b) {
          inversions++;
        }
      }
    }
    return inversions;
  }

  /// Kiểm tra tính giải được chuẩn toán học cho lưới N×N (lẻ & chẵn).
  static bool isSolvable(List<int> tiles, int size) {
    if (tiles.length != size * size) return false;
    final emptyIndex = tiles.indexOf(0);
    if (emptyIndex < 0) return false;

    final inversions = countInversions(tiles);
    if (size.isOdd) {
      return inversions.isEven;
    }

    final emptyRowFromTop = emptyIndex ~/ size;
    final emptyRowFromBottom = size - emptyRowFromTop; // 1-indexed from bottom
    return (inversions + emptyRowFromBottom).isOdd;
  }

  static List<int> generateSolvableBoard(int size, {math.Random? random}) {
    final rng = random ?? math.Random();
    final tiles = solvedBoard(size);
    for (var attempt = 0; attempt < 16; attempt++) {
      tiles.shuffle(rng);
      if (!isSolvable(tiles, size)) {
        _swapFirstTwoNonZero(tiles);
      }
      if (!isSolved(tiles) && isSolvable(tiles, size)) {
        return List<int>.unmodifiable(tiles);
      }
    }
    // Fallback deterministic non-solved solvable permutation
    final fallback = solvedBoard(size);
    final lastIdx = fallback.length - 1;
    final tmp = fallback[lastIdx];
    fallback[lastIdx] = fallback[lastIdx - 1];
    fallback[lastIdx - 1] = tmp;
    return List<int>.unmodifiable(fallback);
  }

  static void _swapFirstTwoNonZero(List<int> tiles) {
    var first = -1;
    var second = -1;
    for (var i = 0; i < tiles.length; i++) {
      if (tiles[i] == 0) continue;
      if (first == -1) {
        first = i;
      } else {
        second = i;
        break;
      }
    }
    if (first != -1 && second != -1) {
      final tmp = tiles[first];
      tiles[first] = tiles[second];
      tiles[second] = tmp;
    }
  }

  static bool canMove(List<int> tiles, int size, int tileIndex) {
    if (tileIndex < 0 || tileIndex >= tiles.length) return false;
    if (tiles[tileIndex] == 0) return false;
    final emptyIndex = tiles.indexOf(0);
    if (emptyIndex < 0) return false;

    final r1 = tileIndex ~/ size;
    final c1 = tileIndex % size;
    final r2 = emptyIndex ~/ size;
    final c2 = emptyIndex % size;
    return (r1 - r2).abs() + (c1 - c2).abs() == 1;
  }

  static List<int> moveTile(List<int> tiles, int size, int tileIndex) {
    if (!canMove(tiles, size, tileIndex)) return tiles;
    final emptyIndex = tiles.indexOf(0);
    final next = List<int>.from(tiles);
    next[emptyIndex] = next[tileIndex];
    next[tileIndex] = 0;
    return next;
  }

  static int calculateScore({
    required int size,
    required int durationSeconds,
    required int movesCount,
  }) {
    final sizeMultiplier = switch (size) {
      3 => 1000,
      4 => 2500,
      _ => 5000,
    };
    final penalty = durationSeconds * 4 + movesCount * 3;
    return math.max(100, sizeMultiplier - penalty);
  }
}
