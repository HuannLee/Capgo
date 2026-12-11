import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/engines/sliding_puzzle_engine.dart';
import '../../domain/entities/game_score.dart';
import '../controllers/games_controller.dart';

/// Màn hình 07.07 - 07.10: Game Xếp hình trượt (3×3, 4×4, 5×5 + Tạm dừng + Kỷ lục).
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
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(
          isNewBest ? 'Kỷ lục mới ($sizeKey)!' : 'Hoàn thành $sizeKey!',
        ),
        content: Text(
          'Thời gian: ${_formatClock(seconds)}\n'
          'Số bước trượt: $moves lượt\n'
          'Điểm số: $score điểm (đã lưu lên BXH).',
        ),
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
              _resetBoard();
            },
            child: const Text('Chơi lại'),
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
    final userId = ref.watch(authControllerProvider).user?.id;
    final stats = ref.watch(gamesControllerProvider).statsFor(userId);
    final bestSec = switch (_size) {
      3 => stats.bestPuzzleSeconds3x3,
      4 => stats.bestPuzzleSeconds4x4,
      _ => stats.bestPuzzleSeconds5x5,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Xếp hình trượt'),
        actions: [
          if (_hasStarted && !_isWon)
            IconButton(
              tooltip: _isPaused ? 'Tiếp tục' : 'Tạm dừng',
              onPressed: _togglePause,
              icon: Icon(
                _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              ),
            ),
          IconButton(
            tooltip: 'Xáo trộn mới',
            onPressed: () => _resetBoard(),
            icon: const Icon(Icons.shuffle_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 3, label: Text('3×3 Dễ')),
              ButtonSegment(value: 4, label: Text('4×4 Vừa')),
              ButtonSegment(value: 5, label: Text('5×5 Khó')),
            ],
            selected: {_size},
            onSelectionChanged: (sel) => _resetBoard(newSize: sel.first),
          ),
          const SizedBox(height: 12),
          PaperCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _PuzzleMetric(
                  label: 'Thời gian',
                  value: _formatClock(_elapsedSeconds),
                  isDark: isDark,
                ),
                _PuzzleMetric(
                  label: 'Số bước',
                  value: '$_moves',
                  isDark: isDark,
                ),
                _PuzzleMetric(
                  label: 'Kỷ lục ${_size}x$_size',
                  value: bestSec == null ? '--:--' : _formatClock(bestSec),
                  isDark: isDark,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 356),
              child: AspectRatio(
                aspectRatio: 1,
                child: _isPaused
                    ? PaperCard(
                        backgroundColor: isDark
                            ? AppColors.darkSurfaceElevated
                            : AppColors.bgWarm,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.pause_circle_outline_rounded,
                              size: 48,
                              color: isDark
                                  ? AppColors.darkPrimary
                                  : AppColors.primary,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Đã tạm dừng trò chơi',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Đồng hồ đã dừng lại để giữ công bằng.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: 180,
                              child: ElevatedButton(
                                onPressed: _togglePause,
                                child: const Text('Tiếp tục chơi'),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurfaceElevated
                              : AppColors.bgSoft,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.border,
                          ),
                        ),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _tiles.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: _size,
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6,
                          ),
                          itemBuilder: (_, index) {
                            final value = _tiles[index];
                            if (value == 0) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: (isDark
                                          ? AppColors.darkBgMain
                                          : AppColors.bgMain)
                                      .withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              );
                            }

                            final isCorrectSlot = value == index + 1;
                            final tileColor = isCorrectSlot
                                ? AppColors.successSurface
                                : (isDark
                                    ? AppColors.darkSurface
                                    : AppColors.bgWhite);

                            return Material(
                              color: tileColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: isCorrectSlot
                                      ? AppColors.success
                                      : (isDark
                                          ? AppColors.darkBorder
                                          : AppColors.border),
                                ),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _onTileTap(index),
                                child: Center(
                                  child: Text(
                                    '$value',
                                    style: TextStyle(
                                      fontSize: _size == 5
                                          ? 18
                                          : (_size == 4 ? 22 : 28),
                                      fontWeight: FontWeight.w800,
                                      color: isCorrectSlot
                                          ? AppColors.success
                                          : (isDark
                                              ? AppColors.darkTextPrimary
                                              : AppColors.textPrimary),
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
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _hasStarted && !_isWon ? _togglePause : null,
                  icon: Icon(
                    _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  ),
                  label: Text(_isPaused ? 'Tiếp tục' : 'Tạm dừng'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _resetBoard(),
                  icon: const Icon(Icons.shuffle_rounded),
                  label: const Text('Xáo trộn lại'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PuzzleMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;

  const _PuzzleMetric({
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: isDark ? AppColors.darkPrimary : AppColors.primary,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color:
                isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
