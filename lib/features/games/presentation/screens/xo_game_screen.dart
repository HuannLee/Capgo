import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/engines/xo_engine.dart';
import '../../domain/entities/game_score.dart';
import '../controllers/games_controller.dart';

/// Màn hình 07.04 - 07.06: Game Cờ Caro / XO 3×3 (Minimax AI & 2 người).
class XoGameScreen extends ConsumerStatefulWidget {
  const XoGameScreen({super.key});

  @override
  ConsumerState<XoGameScreen> createState() => _XoGameScreenState();
}

class _XoGameScreenState extends ConsumerState<XoGameScreen> {
  List<XoSymbol?> _board = List<XoSymbol?>.filled(9, null);
  XoMode _mode = XoMode.vsAi;
  XoDifficulty _difficulty = XoDifficulty.medium;
  XoSymbol _playerSymbol = XoSymbol.x;
  XoSymbol _turn = XoSymbol.x;
  XoOutcome _outcome = XoOutcome.playing;
  List<int> _winningLine = const [];

  int _xWins = 0;
  int _oWins = 0;
  int _draws = 0;
  int _playerMoves = 0;
  int _elapsedSeconds = 0;
  bool _aiThinking = false;
  Timer? _clockTimer;
  Timer? _aiTimer;

  @override
  void initState() {
    super.initState();
    _startNewRound(resetScoreboard: false);
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _aiTimer?.cancel();
    super.dispose();
  }

  void _ensureClockRunning() {
    if (_clockTimer != null) return;
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _outcome != XoOutcome.playing) return;
      setState(() => _elapsedSeconds++);
    });
  }

  void _startNewRound({required bool resetScoreboard}) {
    _clockTimer?.cancel();
    _clockTimer = null;
    _aiTimer?.cancel();
    setState(() {
      _board = List<XoSymbol?>.filled(9, null);
      _turn = XoSymbol.x;
      _outcome = XoOutcome.playing;
      _winningLine = const [];
      _playerMoves = 0;
      _elapsedSeconds = 0;
      _aiThinking = false;
      if (resetScoreboard) {
        _xWins = 0;
        _oWins = 0;
        _draws = 0;
      }
    });

    if (_mode == XoMode.vsAi && _playerSymbol == XoSymbol.o) {
      _scheduleAiMove();
    }
  }

  void _onCellTap(int index) {
    if (_outcome != XoOutcome.playing || _aiThinking) return;
    if (_board[index] != null) return;
    if (_mode == XoMode.vsAi && _turn != _playerSymbol) return;

    _ensureClockRunning();
    setState(() {
      _board[index] = _turn;
      if (_mode == XoMode.twoPlayers || _turn == _playerSymbol) {
        _playerMoves++;
      }
    });

    if (_evaluateAndMaybeFinish()) return;

    setState(() => _turn = _turn.opposite);
    if (_mode == XoMode.vsAi && _turn != _playerSymbol) {
      _scheduleAiMove();
    }
  }

  void _scheduleAiMove() {
    setState(() => _aiThinking = true);
    _aiTimer?.cancel();
    _aiTimer = Timer(const Duration(milliseconds: 220), () {
      if (!mounted || _outcome != XoOutcome.playing) return;
      _ensureClockRunning();
      final aiSymbol = _playerSymbol.opposite;
      final move = XoEngine.chooseAiMove(
        board: _board,
        aiSymbol: aiSymbol,
        difficulty: _difficulty,
      );
      setState(() {
        _aiThinking = false;
        if (move != null && _board[move] == null) {
          _board[move] = aiSymbol;
        }
      });
      if (_evaluateAndMaybeFinish()) return;
      setState(() => _turn = _turn.opposite);
    });
  }

  bool _evaluateAndMaybeFinish() {
    final win = XoEngine.checkWinner(_board);
    final outcome = XoEngine.evaluateOutcome(_board);
    if (outcome == XoOutcome.playing) return false;

    _clockTimer?.cancel();
    _clockTimer = null;
    setState(() {
      _outcome = outcome;
      _winningLine = win?.line ?? const [];
      if (outcome == XoOutcome.xWon) {
        _xWins++;
      } else if (outcome == XoOutcome.oWon) {
        _oWins++;
      } else {
        _draws++;
      }
    });

    final playerWon = _mode == XoMode.twoPlayers
        ? outcome != XoOutcome.draw
        : (outcome == XoOutcome.xWon && _playerSymbol == XoSymbol.x) ||
            (outcome == XoOutcome.oWon && _playerSymbol == XoSymbol.o);

    final score = playerWon
        ? XoEngine.calculateScore(
            mode: _mode,
            difficulty: _difficulty,
            movesCount: _playerMoves,
            durationSeconds: _elapsedSeconds,
          )
        : (outcome == XoOutcome.draw ? 50 : 0);

    if (playerWon) {
      unawaited(
        ref.read(gamesControllerProvider.notifier).recordScore(
              gameType: GameType.xo,
              modeOrSize:
                  _mode == XoMode.twoPlayers ? '2p' : _difficulty.storageKey,
              durationSeconds: _elapsedSeconds,
              movesCount: _playerMoves,
              score: score,
              won: true,
            ),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showOutcomeDialog(outcome: outcome, score: score, playerWon: playerWon);
    });
    return true;
  }

  void _showOutcomeDialog({
    required XoOutcome outcome,
    required int score,
    required bool playerWon,
  }) {
    final String title;
    final String subtitle;
    if (outcome == XoOutcome.draw) {
      title = 'Ván đấu hòa!';
      subtitle = 'Thế trận cân bằng · Cộng $score điểm khích lệ.';
    } else if (_mode == XoMode.twoPlayers) {
      title = 'Người chơi ${outcome == XoOutcome.xWon ? 'X' : 'O'} chiến thắng!';
      subtitle = 'Hoàn thành sau $_playerMoves lượt (${_elapsedSeconds}s) · +$score điểm.';
    } else if (playerWon) {
      title = 'Bạn đã thắng!';
      subtitle =
          'Thắng AI độ khó ${_difficultyLabel(_difficulty)} trong ${_elapsedSeconds}s · +$score điểm vào BXH.';
    } else {
      title = 'Máy đã thắng!';
      subtitle = 'Thử lại ván mới hoặc đổi chiến thuật nhé.';
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(subtitle),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push('/games/leaderboard');
            },
            child: const Text('Bảng xếp hạng'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _startNewRound(resetScoreboard: false);
            },
            child: const Text('Chơi ván mới'),
          ),
        ],
      ),
    );
  }

  String _difficultyLabel(XoDifficulty d) => switch (d) {
        XoDifficulty.easy => 'Dễ',
        XoDifficulty.medium => 'Vừa',
        XoDifficulty.hard => 'Khó',
      };

  String _formatClock(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusText = _outcome == XoOutcome.playing
        ? (_aiThinking
            ? 'Máy đang suy nghĩ...'
            : 'Lượt của ${_turn.label}')
        : (_outcome == XoOutcome.draw
            ? 'Kết quả: Hòa'
            : 'Người thắng: ${_outcome == XoOutcome.xWon ? 'X' : 'O'}');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cờ Caro (XO) · 3 × 3'),
        actions: [
          IconButton(
            tooltip: 'Đặt lại tỉ số',
            onPressed: () => _startNewRound(resetScoreboard: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<XoMode>(
            segments: const [
              ButtonSegment(
                value: XoMode.vsAi,
                label: Text('Với máy'),
                icon: Icon(Icons.smart_toy_outlined),
              ),
              ButtonSegment(
                value: XoMode.twoPlayers,
                label: Text('2 người'),
                icon: Icon(Icons.people_outline),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (sel) {
              setState(() => _mode = sel.first);
              _startNewRound(resetScoreboard: true);
            },
          ),
          if (_mode == XoMode.vsAi) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    children: XoDifficulty.values.map((d) {
                      return ChoiceChip(
                        label: Text(_difficultyLabel(d)),
                        selected: _difficulty == d,
                        onSelected: (_) {
                          setState(() => _difficulty = d);
                          _startNewRound(resetScoreboard: false);
                        },
                      );
                    }).toList(),
                  ),
                ),
                ChoiceChip(
                  label: Text('Bạn: ${_playerSymbol.label}'),
                  selected: true,
                  onSelected: (_) {
                    setState(() => _playerSymbol = _playerSymbol.opposite);
                    _startNewRound(resetScoreboard: false);
                  },
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          PaperCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _ScoreCounter(label: 'X thắng', value: _xWins, color: AppColors.primary),
                _ScoreCounter(
                  label: 'Hòa',
                  value: _draws,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
                _ScoreCounter(label: 'O thắng', value: _oWins, color: AppColors.success),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                statusText,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              Text(
                _formatClock(_elapsedSeconds),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: AspectRatio(
                aspectRatio: 1,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 9,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                  ),
                  itemBuilder: (_, index) {
                    final symbol = _board[index];
                    final isWinningCell = _winningLine.contains(index);
                    final cellBg = isWinningCell
                        ? AppColors.successSurface
                        : (isDark ? AppColors.darkSurface : AppColors.bgWhite);

                    return Material(
                      color: cellBg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isWinningCell
                              ? AppColors.success
                              : (isDark ? AppColors.darkBorder : AppColors.border),
                          width: isWinningCell ? 2 : 1,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _onCellTap(index),
                        child: Center(
                          child: Text(
                            symbol?.label ?? '',
                            style: TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                              color: symbol == XoSymbol.x
                                  ? (isDark ? AppColors.darkPrimary : AppColors.primary)
                                  : AppColors.success,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () => _startNewRound(resetScoreboard: false),
            icon: const Icon(Icons.replay_rounded),
            label: const Text('Chơi ván mới'),
          ),
        ],
      ),
    );
  }
}

class _ScoreCounter extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _ScoreCounter({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}
