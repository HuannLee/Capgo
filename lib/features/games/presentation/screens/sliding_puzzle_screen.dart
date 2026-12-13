import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/engines/sliding_puzzle_engine.dart';
import '../../domain/entities/game_score.dart';
import '../controllers/games_controller.dart';

/// Game Xếp hình trượt (3×3, 4×4, 5×5 + Tạm dừng + Kỷ lục).
class SlidingPuzzleScreen extends ConsumerStatefulWidget {
  const SlidingPuzzleScreen({super.key});

  @override
  ConsumerState<SlidingPuzzleScreen> createState() =>
      _SlidingPuzzleScreenState();
}

class _SlidingPuzzleScreenState extends ConsumerState<SlidingPuzzleScreen> {
  int _size = 3;
  late List<int> _tiles;
  int _moves = 0;
  int _elapsedSeconds = 0;
  bool _hasStarted = false;
  bool _isPaused = false;
  bool _isWon = false;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _tiles = SlidingPuzzleEngine.generateSolvableBoard(_size);
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  void _startTimerIfNeeded() {
    if (_clockTimer != null || _isPaused || _isWon) return;
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isPaused || _isWon) return;
      setState(() => _elapsedSeconds++);
    });
  }

  void _resetBoard({int? newSize}) {
    _clockTimer?.cancel();
    _clockTimer = null;
    setState(() {
      if (newSize != null) _size = newSize;
      _tiles = SlidingPuzzleEngine.generateSolvableBoard(_size);
      _moves = 0;
      _elapsedSeconds = 0;
      _hasStarted = false;
      _isPaused = false;
      _isWon = false;
    });
  }

  void _togglePause() {
    if (!_hasStarted || _isWon) return;
    setState(() => _isPaused = !_isPaused);
    if (_isPaused) {
      _clockTimer?.cancel();
      _clockTimer = null;
    } else {
      _startTimerIfNeeded();
    }
  }

  void _onTileTap(int index) {
    if (_isPaused || _isWon) return;
    if (!SlidingPuzzleEngine.canMove(_tiles, _size, index)) return;

    if (!_hasStarted) {
      _hasStarted = true;
      _startTimerIfNeeded();
    }

    final nextTiles = SlidingPuzzleEngine.moveTile(_tiles, _size, index);
    final nextMoves = _moves + 1;
    final solved = SlidingPuzzleEngine.isSolved(nextTiles);

    setState(() {
      _tiles = nextTiles;
      _moves = nextMoves;
      _isWon = solved;
    });

    if (solved) {
      _clockTimer?.cancel();
      _clockTimer = null;
      _handleVictory(moves: nextMoves, seconds: _elapsedSeconds);
    }
  }

  Future<void> _handleVictory({
    required int moves,
    required int seconds,
  }) async {
    final sizeKey = '${_size}x$_size';
    final score = SlidingPuzzleEngine.calculateScore(
      size: _size,
      durationSeconds: seconds,
      movesCount: moves,
    );

    final userId = ref.read(authControllerProvider).user?.id;
    final currentStats = ref.read(gamesControllerProvider).statsFor(userId);
    final prevBest = switch (_size) {
      3 => currentStats.bestPuzzleSeconds3x3,
      4 => currentStats.bestPuzzleSeconds4x4,
      _ => currentStats.bestPuzzleSeconds5x5,
    };
    final isNewBest = prevBest == null || seconds < prevBest;

    await ref.read(gamesControllerProvider.notifier).recordScore(
          gameType: GameType.slidingPuzzle,
          modeOrSize: sizeKey,
          durationSeconds: seconds,
          movesCount: moves,
          score: score,
          won: true,
        );

    if (!mounted) return;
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
              child: Icon(
                Icons.emoji_events_rounded,
                size: 20,
                color: primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isNewBest ? 'Kỷ lục mới ($sizeKey)!' : 'Hoàn thành $sizeKey!',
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
              'Thời gian: ${_formatClock(seconds)}\n'
              'Số bước trượt: $moves lượt\n'
              'Điểm số: $score điểm (đã lưu lên BXH).',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.55,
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
              _resetBoard();
            },
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: primaryOnFill,
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Chơi lại',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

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
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final correctTileBg = isDark
        ? AppColors.success.withValues(alpha: 0.22)
        : AppColors.successSurface;
    final correctTileText =
        isDark ? const Color(0xFFAEC493) : AppColors.success;

    final userId = ref.watch(authControllerProvider).user?.id;
    final stats = ref.watch(gamesControllerProvider).statsFor(userId);
    final bestSec = switch (_size) {
      3 => stats.bestPuzzleSeconds3x3,
      4 => stats.bestPuzzleSeconds4x4,
      _ => stats.bestPuzzleSeconds5x5,
    };

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Xếp hình trượt',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
        actions: [
          if (_hasStarted && !_isWon) ...[
            _HeaderCircleButton(
              tooltip: _isPaused ? 'Tiếp tục' : 'Tạm dừng',
              icon: _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              surface: surface,
              borderColor: borderColor,
              iconColor: textPrimary,
              onTap: _togglePause,
            ),
            const SizedBox(width: 8),
          ],
          _HeaderCircleButton(
            tooltip: 'Xáo trộn mới',
            icon: Icons.shuffle_rounded,
            surface: surface,
            borderColor: borderColor,
            iconColor: textPrimary,
            onTap: () => _resetBoard(),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Size Segmented Control
          _PuzzleSizeSegmentedBar(
            currentSize: _size,
            trackColor: softFill,
            activeColor: surface,
            borderColor: borderColor,
            activeText: textPrimary,
            inactiveText: secondaryText,
            isDark: isDark,
            onSelect: (size) => _resetBoard(newSize: size),
          ),

          const SizedBox(height: 14),

          // Metrics Strip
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
                  child: _PuzzleMetric(
                    label: 'Thời gian',
                    value: _formatClock(_elapsedSeconds),
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
                Container(width: 1, height: 28, color: borderColor),
                Expanded(
                  child: _PuzzleMetric(
                    label: 'Số bước',
                    value: '$_moves',
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
                Container(width: 1, height: 28, color: borderColor),
                Expanded(
                  child: _PuzzleMetric(
                    label: 'Kỷ lục ${_size}x$_size',
                    value: bestSec == null ? '--:--' : _formatClock(bestSec),
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Puzzle Board
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: AspectRatio(
                aspectRatio: 1,
                child: _isPaused
                    ? Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: warmFill,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: borderColor),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: surface,
                                shape: BoxShape.circle,
                                border: Border.all(color: borderColor),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.pause_rounded,
                                size: 30,
                                color: primary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Đã tạm dừng trò chơi',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Đồng hồ đã dừng lại để giữ công bằng.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: secondaryText,
                              ),
                            ),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              onPressed: _togglePause,
                              style: FilledButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: primaryOnFill,
                                minimumSize: const Size(180, 44),
                                shape: const StadiumBorder(),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text(
                                'Tiếp tục chơi',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: softFill,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: borderColor),
                        ),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _tiles.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: _size,
                            mainAxisSpacing: _size == 5 ? 5 : 7,
                            crossAxisSpacing: _size == 5 ? 5 : 7,
                          ),
                          itemBuilder: (_, index) {
                            final value = _tiles[index];
                            if (value == 0) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: canvas.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(
                                    _size == 5 ? 10 : 13,
                                  ),
                                ),
                              );
                            }

                            final isCorrectSlot = value == index + 1;
                            final tileRadius = _size == 5 ? 10.0 : 13.0;

                            return Material(
                              color: isCorrectSlot ? correctTileBg : surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(tileRadius),
                                side: BorderSide(
                                  color: isCorrectSlot
                                      ? AppColors.success
                                      : borderColor,
                                  width: isCorrectSlot ? 1.4 : 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => _onTileTap(index),
                                child: Center(
                                  child: Text(
                                    '$value',
                                    style: TextStyle(
                                      fontSize: _size == 5
                                          ? 18
                                          : (_size == 4 ? 23 : 29),
                                      fontWeight: FontWeight.w800,
                                      color: isCorrectSlot
                                          ? correctTileText
                                          : textPrimary,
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

          const SizedBox(height: 18),

          // Bottom Action Controls
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _hasStarted && !_isWon ? _togglePause : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textPrimary,
                    disabledForegroundColor:
                        secondaryText.withValues(alpha: 0.5),
                    side: BorderSide(color: borderColor),
                    minimumSize: const Size(0, 46),
                    shape: const StadiumBorder(),
                  ),
                  icon: Icon(
                    _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    size: 19,
                  ),
                  label: Text(
                    _isPaused ? 'Tiếp tục' : 'Tạm dừng',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _resetBoard(),
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: primaryOnFill,
                    minimumSize: const Size(0, 46),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.shuffle_rounded, size: 19),
                  label: const Text(
                    'Xáo trộn lại',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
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

class _PuzzleSizeSegmentedBar extends StatelessWidget {
  final int currentSize;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<int> onSelect;

  const _PuzzleSizeSegmentedBar({
    required this.currentSize,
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
      (3, '3×3 Dễ'),
      (4, '4×4 Vừa'),
      (5, '5×5 Khó'),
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
          final active = currentSize == entry.$1;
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
                child: Text(
                  entry.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                    color: active ? activeText : inactiveText,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PuzzleMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color primary;
  final Color secondaryText;

  const _PuzzleMetric({
    required this.label,
    required this.value,
    required this.primary,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            color: secondaryText,
          ),
        ),
      ],
    );
  }
}