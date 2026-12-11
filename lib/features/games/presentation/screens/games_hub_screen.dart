import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/game_score.dart';
import '../controllers/games_controller.dart';

/// Màn hình 07.01 - Trung tâm giải trí sinh viên.
class GamesHubScreen extends ConsumerWidget {
  const GamesHubScreen({super.key});

  String _formatDuration(int? seconds) {
    if (seconds == null) return '--:--';
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = ref.watch(authControllerProvider).user;
    final state = ref.watch(gamesControllerProvider);
    final stats = state.statsFor(user?.id);
    final topPuzzle = state
        .leaderboard(gameType: GameType.slidingPuzzle, modeOrSize: '3x3')
        .take(3)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Giải trí'),
        actions: [
          IconButton(
            tooltip: 'Luật chơi',
            onPressed: () => context.push('/games/rules'),
            icon: const Icon(Icons.help_outline_rounded),
          ),
          IconButton(
            tooltip: 'Bảng xếp hạng',
            onPressed: () => context.push('/games/leaderboard'),
            icon: const Icon(Icons.emoji_events_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(gamesControllerProvider.notifier).loadScores(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Một khoảng nghỉ nhỏ cho ngày học dài.',
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            PaperCard(
              backgroundColor:
                  isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CHẬM LẠI MỘT CHÚT · 5 phút thư giãn',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.darkPrimary : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Your break. Your pace.',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _StatPill(
                        label: 'Thắng XO',
                        value: '${stats.xoWins}',
                        isDark: isDark,
                      ),
                      const SizedBox(width: 8),
                      _StatPill(
                        label: 'Hoàn thành 3×3',
                        value: _formatDuration(stats.bestPuzzleSeconds3x3),
                        isDark: isDark,
                      ),
                      const SizedBox(width: 8),
                      _StatPill(
                        label: 'Tổng ván',
                        value: '${stats.totalGames}',
                        isDark: isDark,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PaperCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    onTap: () => context.push('/games/leaderboard'),
                    child: Row(
                      children: [
                        Icon(
                          Icons.emoji_events_outlined,
                          color: isDark
                              ? AppColors.darkPrimary
                              : AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Bảng xếp hạng',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PaperCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    onTap: () => context.push('/games/rules'),
                    child: Row(
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          color: isDark
                              ? AppColors.darkPrimary
                              : AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Luật chơi & Điểm',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            PaperCard(
              onTap: () => context.push('/games/xo'),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor:
                      isDark ? AppColors.darkSurfaceElevated : AppColors.bgSoft,
                  child: Icon(
                    Icons.close,
                    color: isDark ? AppColors.darkPrimary : AppColors.primary,
                  ),
                ),
                title: const Text(
                  'Cờ Caro (XO) · 3 × 3',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Đấu trí cùng máy (Dễ / Vừa / Minimax Khó) hoặc 2 người',
                ),
                trailing: Icon(
                  Icons.play_arrow_rounded,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            PaperCard(
              onTap: () => context.push('/games/puzzle'),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor:
                      isDark ? AppColors.darkSurfaceElevated : AppColors.bgSoft,
                  child: Icon(
                    Icons.grid_on,
                    color: isDark ? AppColors.darkPrimary : AppColors.primary,
                  ),
                ),
                title: const Text(
                  'Xếp hình trượt (Sliding Puzzle)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Trượt các ô số 3×3, 4×4, 5×5 & lưu kỷ lục thời gian',
                ),
                trailing: Icon(
                  Icons.play_arrow_rounded,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                ),
              ),
            ),
            if (topPuzzle.isNotEmpty) ...[
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Top 3 Xếp hình 3×3',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  TextButton(
                    onPressed: () => context.push('/games/leaderboard'),
                    child: const Text('Xem BXH'),
                  ),
                ],
              ),
              PaperCard(
                child: Column(
                  children: [
                    for (var i = 0; i < topPuzzle.length; i++) ...[
                      if (i > 0) const Divider(height: 14),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: i == 0
                                ? AppColors.creamHighlight
                                : (isDark
                                    ? AppColors.darkSurfaceElevated
                                    : AppColors.bgSoft),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              topPuzzle[i].playerName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            '${_formatDuration(topPuzzle[i].durationSeconds)} · ${topPuzzle[i].movesCount} bước',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.darkPrimary
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;

  const _StatPill({
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.bgWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
