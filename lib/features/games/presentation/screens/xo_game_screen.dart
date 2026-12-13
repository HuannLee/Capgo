import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/engines/xo_engine.dart';
import '../../domain/entities/game_score.dart';
import '../controllers/games_controller.dart';

/// Game Cờ Caro / XO 3×3 (Minimax AI & 2 người).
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
      if (mounted) {
        _showOutcomeDialog(
          outcome: outcome,
          score: score,
          playerWon: playerWon,
        );
      }
    });
    return true;
  }

  void _showOutcomeDialog({
    required XoOutcome outcome,
    required int score,
    required bool playerWon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final String title;
    final String subtitle;
    final IconData icon;
    if (outcome == XoOutcome.draw) {
      title = 'Ván đấu hòa!';
      subtitle = 'Thế trận cân bằng · Cộng $score điểm khích lệ.';
      icon = Icons.handshake_outlined;
    } else if (_mode == XoMode.twoPlayers) {
      title = 'Người chơi ${outcome == XoOutcome.xWon ? 'X' : 'O'} chiến thắng!';
      subtitle =
          'Hoàn thành sau $_playerMoves lượt (${_elapsedSeconds}s) · +$score điểm.';
      icon = Icons.emoji_events_rounded;
    } else if (playerWon) {
      title = 'Bạn đã thắng!';
      subtitle =
          'Thắng AI độ khó ${_difficultyLabel(_difficulty)} trong ${_elapsedSeconds}s · +$score điểm vào BXH.';
      icon = Icons.emoji_events_rounded;
    } else {
      title = 'Máy đã thắng!';
      subtitle = 'Thử lại ván mới hoặc đổi chiến thuật nhé.';
      icon = Icons.smart_toy_outlined;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: isDark ? 0.2 : 0.14),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 20, color: primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: softFill,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              subtitle,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: textPrimary,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push('/games/leaderboard');
            },
            style: TextButton.styleFrom(foregroundColor: secondaryText),
            child: const Text(
              'Bảng xếp hạng',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _startNewRound(resetScoreboard: false);
            },
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: primaryOnFill,
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Chơi ván mới',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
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
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final oColor = isDark ? const Color(0xFFAEC493) : AppColors.success;
    final winningCellBg = isDark
        ? AppColors.success.withValues(alpha: 0.22)
        : AppColors.successSurface;

    final statusText = _outcome == XoOutcome.playing
        ? (_aiThinking ? 'Máy đang suy nghĩ...' : 'Lượt của ${_turn.label}')
        : (_outcome == XoOutcome.draw
            ? 'Kết quả: Hòa'
            : 'Người thắng: ${_outcome == XoOutcome.xWon ? 'X' : 'O'}');

    final statusDotColor = _outcome == XoOutcome.playing
        ? (_turn == XoSymbol.x ? primary : oColor)
        : (_outcome == XoOutcome.draw ? secondaryText : oColor);

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Cờ Caro (XO) · 3 × 3',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
        actions: [
          _HeaderCircleButton(
            tooltip: 'Đặt lại tỉ số',
            icon: Icons.refresh_rounded,
            surface: surface,
            borderColor: borderColor,
            iconColor: textPrimary,
            onTap: () => _startNewRound(resetScoreboard: true),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Mode Segmented Control
          _XoModeSegmentedBar(
            currentMode: _mode,
            trackColor: softFill,
            activeColor: surface,
            borderColor: borderColor,
            activeText: textPrimary,
            inactiveText: secondaryText,
            isDark: isDark,
            onSelect: (mode) {
              setState(() => _mode = mode);
              _startNewRound(resetScoreboard: true);
            },
          ),

          // AI Difficulty & Symbol Controls
          if (_mode == XoMode.vsAi) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: XoDifficulty.values.map((d) {
                        final active = _difficulty == d;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () {
                              setState(() => _difficulty = d);
                              _startNewRound(resetScoreboard: false);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: active ? primary : softFill,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: active ? primary : borderColor,
                                  width: 0.9,
                                ),
                              ),
                              child: Text(
                                _difficultyLabel(d),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: active ? primaryOnFill : secondaryText,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
                  shape: StadiumBorder(
                    side: BorderSide(color: primary.withValues(alpha: 0.4)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      setState(() => _playerSymbol = _playerSymbol.opposite);
                      _startNewRound(resetScoreboard: false);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: 15,
                            color: primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Bạn: ${_playerSymbol.label}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 14),

          // Scoreboard Card
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ScoreCounter(
                    label: 'X thắng',
                    value: _xWins,
                    color: primary,
                    labelColor: secondaryText,
                  ),
                ),
                Container(width: 1, height: 28, color: borderColor),
                Expanded(
                  child: _ScoreCounter(
                    label: 'Hòa',
                    value: _draws,
                    color: secondaryText,
                    labelColor: secondaryText,
                  ),
                ),
                Container(width: 1, height: 28, color: borderColor),
                Expanded(
                  child: _ScoreCounter(
                    label: 'O thắng',
                    value: _oWins,
                    color: oColor,
                    labelColor: secondaryText,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Status & Timer Row
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: statusDotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: softFill,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 14,
                      color: primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatClock(_elapsedSeconds),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 3x3 Board
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 344),
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderColor),
                  ),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 9,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                    ),
                    itemBuilder: (_, index) {
                      final symbol = _board[index];
                      final isWinningCell = _winningLine.contains(index);

                      return Material(
                        color: isWinningCell ? winningCellBg : surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isWinningCell
                                ? AppColors.success
                                : borderColor,
                            width: isWinningCell ? 2 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _onCellTap(index),
                          child: Center(
                            child: Text(
                              symbol?.label ?? '',
                              style: TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w800,
                                height: 1,
                                color: symbol == XoSymbol.x ? primary : oColor,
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
          ),

          const SizedBox(height: 20),

          // New Round Button
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _startNewRound(resetScoreboard: false),
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: primaryOnFill,
                minimumSize: const Size(double.infinity, 48),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.replay_rounded, size: 20),
              label: const Text(
                'Chơi ván mới',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color surface;
  final Color borderColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _HeaderCircleButton({
    required this.tooltip,
    required this.icon,
    required this.surface,
    required this.borderColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: surface,
        shape: CircleBorder(
          side: BorderSide(color: borderColor, width: 1),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 19, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class _XoModeSegmentedBar extends StatelessWidget {
  final XoMode currentMode;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<XoMode> onSelect;

  const _XoModeSegmentedBar({
    required this.currentMode,
    required this.trackColor,
    required this.activeColor,
    required this.borderColor,
    required this.activeText,
    required this.inactiveText,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      (XoMode.vsAi, 'Với máy', Icons.smart_toy_outlined),
      (XoMode.twoPlayers, '2 người', Icons.people_outline_rounded),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        children: items.map((entry) {
          final active = currentMode == entry.$1;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(entry.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: active ? activeColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.28 : 0.07),
                            blurRadius: 6,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      entry.$3,
                      size: 16,
                      color: active ? activeText : inactiveText,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      entry.$2,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                        color: active ? activeText : inactiveText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ScoreCounter extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final Color labelColor;

  const _ScoreCounter({
    required this.label,
    required this.value,
    required this.color,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$value',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: labelColor,
          ),
        ),
      ],
    );
  }
}