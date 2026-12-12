import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/game_score.dart';
import '../controllers/games_controller.dart';

/// Trung tâm giải trí sinh viên.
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
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final user = ref.watch(authControllerProvider).user;
    final state = ref.watch(gamesControllerProvider);
    final stats = state.statsFor(user?.id);
    final topPuzzle = state
        .leaderboard(gameType: GameType.slidingPuzzle, modeOrSize: '3x3')
        .take(3)
        .toList();

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 16,
        title: Text(
          'Giải trí',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
        actions: [
          _HeaderCircleButton(
            tooltip: 'Luật chơi',
            icon: Icons.help_outline_rounded,
            surface: surface,
            borderColor: borderColor,
            iconColor: textPrimary,
            onTap: () => context.push('/games/rules'),
          ),
          const SizedBox(width: 8),
          _HeaderCircleButton(
            tooltip: 'Bảng xếp hạng',
            icon: Icons.emoji_events_outlined,
            surface: surface,
            borderColor: borderColor,
            iconColor: textPrimary,
            onTap: () => context.push('/games/leaderboard'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: RefreshIndicator(
        color: primary,
        onRefresh: () =>
            ref.read(gamesControllerProvider.notifier).loadScores(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            Text(
              'Một khoảng nghỉ nhỏ cho ngày học dài.',
              style: TextStyle(
                fontSize: 13,
                color: secondaryText,
              ),
            ),
            const SizedBox(height: 14),

            // Hero Break Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: warmFill,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: isDark ? 0.2 : 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'CHẬM LẠI MỘT CHÚT · 5 phút thư giãn',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                        color: primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Your break. Your pace.',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _StatPill(
                        label: 'Thắng XO',
                        value: '${stats.xoWins}',
                        surface: surface,
                        borderColor: borderColor,
                        textPrimary: textPrimary,
                        secondaryText: secondaryText,
                      ),
                      const SizedBox(width: 8),
                      _StatPill(
                        label: 'Hoàn thành 3×3',
                        value: _formatDuration(stats.bestPuzzleSeconds3x3),
                        surface: surface,
                        borderColor: borderColor,
                        textPrimary: textPrimary,
                        secondaryText: secondaryText,
                      ),
                      const SizedBox(width: 8),
                      _StatPill(
                        label: 'Tổng ván',
                        value: '${stats.totalGames}',
                        surface: surface,
                        borderColor: borderColor,
                        textPrimary: textPrimary,
                        secondaryText: secondaryText,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Quick Links Row
            Row(
              children: [
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.emoji_events_outlined,
                    label: 'Bảng xếp hạng',
                    surface: surface,
                    softFill: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    textPrimary: textPrimary,
                    onTap: () => context.push('/games/leaderboard'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.menu_book_outlined,
                    label: 'Luật chơi & Điểm',
                    surface: surface,
                    softFill: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    textPrimary: textPrimary,
                    onTap: () => context.push('/games/rules'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Games Section
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'TRÒ CHƠI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: secondaryText,
                ),
              ),
            ),

            _GameEntryCard(
              icon: Icons.close_rounded,
              title: 'Cờ Caro (XO) · 3 × 3',
              subtitle:
                  'Đấu trí cùng máy (Dễ / Vừa / Minimax Khó) hoặc 2 người',
              surface: surface,
              softFill: softFill,
              borderColor: borderColor,
              primary: primary,
              primaryOnFill: primaryOnFill,
              textPrimary: textPrimary,
              secondaryText: secondaryText,
              onTap: () => context.push('/games/xo'),
            ),
            const SizedBox(height: 10),
            _GameEntryCard(
              icon: Icons.grid_on_rounded,
              title: 'Xếp hình trượt (Sliding Puzzle)',
              subtitle: 'Trượt các ô số 3×3, 4×4, 5×5 & lưu kỷ lục thời gian',
              surface: surface,
              softFill: softFill,
              borderColor: borderColor,
              primary: primary,
              primaryOnFill: primaryOnFill,
              textPrimary: textPrimary,
              secondaryText: secondaryText,
              onTap: () => context.push('/games/puzzle'),
            ),

            // Top 3 Leaderboard Preview
            if (topPuzzle.isNotEmpty) ...[
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Top 3 Xếp hình 3×3',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/games/leaderboard'),
                    style: TextButton.styleFrom(
                      foregroundColor: primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Xem BXH',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < topPuzzle.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: dividerColor,
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            _RankBadge(
                              rank: i + 1,
                              isDark: isDark,
                              primary: primary,
                              primaryOnFill: primaryOnFill,
                              softFill: softFill,
                              textPrimary: textPrimary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                topPuzzle[i].playerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: primary.withValues(
                                  alpha: isDark ? 0.16 : 0.1,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${_formatDuration(topPuzzle[i].durationSeconds)} · ${topPuzzle[i].movesCount} bước',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                            ),
                          ],
                        ),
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

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color surface;
  final Color borderColor;
  final Color textPrimary;
  final Color secondaryText;

  const _StatPill({
    required this.label,
    required this.value,
    required this.surface,
    required this.borderColor,
    required this.textPrimary,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: textPrimary,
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
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color primary;
  final Color textPrimary;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.surface,
    required this.softFill,
    required this.borderColor,
    required this.primary,
    required this.textPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: softFill,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: primary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GameEntryCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color primary;
  final Color primaryOnFill;
  final Color textPrimary;
  final Color secondaryText;
  final VoidCallback onTap;

  const _GameEntryCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.surface,
    required this.softFill,
    required this.borderColor,
    required this.primary,
    required this.primaryOnFill,
    required this.textPrimary,
    required this.secondaryText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: softFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor, width: 0.8),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: primary, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 20,
                  color: primaryOnFill,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  final int rank;
  final bool isDark;
  final Color primary;
  final Color primaryOnFill;
  final Color softFill;
  final Color textPrimary;

  const _RankBadge({
    required this.rank,
    required this.isDark,
    required this.primary,
    required this.primaryOnFill,
    required this.softFill,
    required this.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    final isFirst = rank == 1;
    final bg = isFirst
        ? primary
        : (rank == 2
            ? primary.withValues(alpha: isDark ? 0.28 : 0.2)
            : softFill);
    final fg = isFirst ? primaryOnFill : (rank == 2 ? primary : textPrimary);

    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '$rank',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}