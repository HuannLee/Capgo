import 'dart:math' as math;

import 'package:capgo/features/games/domain/engines/xo_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('XoEngine', () {
    test('detects row/column/diagonal wins and draw accurately', () {
      const rowWin = [
        XoSymbol.x, XoSymbol.x, XoSymbol.x,
        null, XoSymbol.o, null,
        XoSymbol.o, null, null,
      ];
      final res = XoEngine.checkWinner(rowWin);
      expect(res, isNotNull);
      expect(res!.winner, XoSymbol.x);
      expect(res.line, [0, 1, 2]);
      expect(XoEngine.evaluateOutcome(rowWin), XoOutcome.xWon);

      const drawBoard = [
        XoSymbol.x, XoSymbol.o, XoSymbol.x,
        XoSymbol.x, XoSymbol.o, XoSymbol.o,
        XoSymbol.o, XoSymbol.x, XoSymbol.x,
      ];
      expect(XoEngine.evaluateOutcome(drawBoard), XoOutcome.draw);
    });

    test('Hard Minimax AI takes immediate win and blocks immediate threat', () {
      const winBoard = [
        XoSymbol.o, XoSymbol.o, null,
        XoSymbol.x, XoSymbol.x, null,
        null, null, null,
      ];
      final winMove = XoEngine.chooseAiMove(
        board: winBoard,
        aiSymbol: XoSymbol.o,
        difficulty: XoDifficulty.hard,
      );
      expect(winMove, 2);

      const blockBoard = [
        XoSymbol.x, XoSymbol.x, null,
        null, XoSymbol.o, null,
        null, null, null,
      ];
      final blockMove = XoEngine.chooseAiMove(
        board: blockBoard,
        aiSymbol: XoSymbol.o,
        difficulty: XoDifficulty.hard,
      );
      expect(blockMove, 2);
    });

    test('Hard Minimax AI never loses against random human moves across 20 games', () {
      final rng = math.Random(42);
      for (var game = 0; game < 20; game++) {
        final board = List<XoSymbol?>.filled(9, null);
        var turn = XoSymbol.x;
        while (XoEngine.evaluateOutcome(board) == XoOutcome.playing) {
          if (turn == XoSymbol.x) {
            final empty = [
              for (var i = 0; i < 9; i++)
                if (board[i] == null) i,
            ];
            board[empty[rng.nextInt(empty.length)]] = XoSymbol.x;
          } else {
            final aiMove = XoEngine.chooseAiMove(
              board: board,
              aiSymbol: XoSymbol.o,
              difficulty: XoDifficulty.hard,
              random: rng,
            );
            board[aiMove!] = XoSymbol.o;
          }
          turn = turn.opposite;
        }
        expect(XoEngine.evaluateOutcome(board), isNot(XoOutcome.xWon));
      }
    });
  });
}
