import 'dart:math' as math;

enum XoSymbol {
  x,
  o;

  XoSymbol get opposite => this == XoSymbol.x ? XoSymbol.o : XoSymbol.x;
  String get label => this == XoSymbol.x ? 'X' : 'O';
}

enum XoMode { vsAi, twoPlayers }

enum XoDifficulty {
  easy,
  medium,
  hard;

  String get storageKey => name;
}

enum XoOutcome { playing, xWon, oWon, draw }

class XoWinResult {
  final XoSymbol winner;
  final List<int> line;

  const XoWinResult({required this.winner, required this.line});
}

abstract final class XoEngine {
  static const List<List<int>> winningLines = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];

  static XoWinResult? checkWinner(List<XoSymbol?> board) {
    if (board.length != 9) return null;
    for (final line in winningLines) {
      final a = board[line[0]];
      if (a != null && a == board[line[1]] && a == board[line[2]]) {
        return XoWinResult(winner: a, line: line);
      }
    }
    return null;
  }

  static bool isBoardFull(List<XoSymbol?> board) =>
      board.every((cell) => cell != null);

  static XoOutcome evaluateOutcome(List<XoSymbol?> board) {
    final win = checkWinner(board);
    if (win != null) {
      return win.winner == XoSymbol.x ? XoOutcome.xWon : XoOutcome.oWon;
    }
    if (isBoardFull(board)) return XoOutcome.draw;
    return XoOutcome.playing;
  }

  static int? chooseAiMove({
    required List<XoSymbol?> board,
    required XoSymbol aiSymbol,
    required XoDifficulty difficulty,
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    final available = <int>[];
    for (var i = 0; i < board.length; i++) {
      if (board[i] == null) available.add(i);
    }
    if (available.isEmpty) return null;
    if (evaluateOutcome(board) != XoOutcome.playing) return null;

    if (difficulty == XoDifficulty.easy) {
      return available[rng.nextInt(available.length)];
    }

    if (difficulty == XoDifficulty.medium) {
      final winMove = _findImmediateWinningMove(board, aiSymbol);
      if (winMove != null) return winMove;

      final blockMove = _findImmediateWinningMove(board, aiSymbol.opposite);
      if (blockMove != null) return blockMove;

      if (board[4] == null && rng.nextBool()) return 4;
      return available[rng.nextInt(available.length)];
    }

    // Hard: Full Minimax search with depth scoring
    final copy = List<XoSymbol?>.from(board);
    var bestScore = -1000;
    var bestMove = available.first;

    for (final move in available) {
      copy[move] = aiSymbol;
      final score = _minimax(
        copy,
        depth: 0,
        isMaximizing: false,
        aiSymbol: aiSymbol,
      );
      copy[move] = null;
      if (score > bestScore) {
        bestScore = score;
        bestMove = move;
      }
    }
    return bestMove;
  }

  static int? _findImmediateWinningMove(List<XoSymbol?> board, XoSymbol symbol) {
    final copy = List<XoSymbol?>.from(board);
    for (var i = 0; i < copy.length; i++) {
      if (copy[i] != null) continue;
      copy[i] = symbol;
      final win = checkWinner(copy);
      copy[i] = null;
      if (win != null && win.winner == symbol) {
        return i;
      }
    }
    return null;
  }

  static int _minimax(
    List<XoSymbol?> board, {
    required int depth,
    required bool isMaximizing,
    required XoSymbol aiSymbol,
  }) {
    final win = checkWinner(board);
    if (win != null) {
      return win.winner == aiSymbol ? (10 - depth) : (depth - 10);
    }
    if (isBoardFull(board)) return 0;

    if (isMaximizing) {
      var best = -1000;
      for (var i = 0; i < 9; i++) {
        if (board[i] != null) continue;
        board[i] = aiSymbol;
        best = math.max(
          best,
          _minimax(board, depth: depth + 1, isMaximizing: false, aiSymbol: aiSymbol),
        );
        board[i] = null;
      }
      return best;
    } else {
      var best = 1000;
      final human = aiSymbol.opposite;
      for (var i = 0; i < 9; i++) {
        if (board[i] != null) continue;
        board[i] = human;
        best = math.min(
          best,
          _minimax(board, depth: depth + 1, isMaximizing: true, aiSymbol: aiSymbol),
        );
        board[i] = null;
      }
      return best;
    }
  }

  static int calculateScore({
    required XoMode mode,
    required XoDifficulty difficulty,
    required int movesCount,
    required int durationSeconds,
  }) {
    final base = switch (mode) {
      XoMode.twoPlayers => 100,
      XoMode.vsAi => switch (difficulty) {
          XoDifficulty.easy => 100,
          XoDifficulty.medium => 200,
          XoDifficulty.hard => 400,
        },
    };
    final speedBonus = math.max(0, 60 - durationSeconds);
    final efficiencyBonus = math.max(0, 10 - movesCount) * 10;
    return base + speedBonus + efficiencyBonus;
  }
}
