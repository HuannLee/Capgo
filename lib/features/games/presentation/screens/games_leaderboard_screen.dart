import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/game_score.dart';
import '../controllers/games_controller.dart';

/// Bảng xếp hạng Minigame từ `game_scores`.
class GamesLeaderboardScreen extends ConsumerStatefulWidget {
  const GamesLeaderboardScreen({super.key});

  @override
  ConsumerState<GamesLeaderboardScreen> createState() =>
      _GamesLeaderboardScreenState();
}

class _GamesLeaderboardScreenState
    extends ConsumerState<GamesLeaderboardScreen> {
  GameType _gameType = GameType.slidingPuzzle;
  String _modeFilter = '3x3';

  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _modeLabel(String mode) {
    return switch (mode) {
      'all' => 'Tất cả',
      'hard' => 'AI Khó',
      'medium' => 'AI Vừa',
      'easy' => 'AI Dễ',
      '2p' => '2 người',
      _ => mode,
    };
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
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final meId = ref.watch(authControllerProvider).user?.id;
    final state = ref.watch(gamesControllerProvider);
    final filters = _gameType == GameType.slidingPuzzle
        ? const ['all', '3x3', '4x4', '5x5']
        : const ['all', 'hard', 'medium', 'easy', '2p'];

    if (!filters.contains(_modeFilter)) {
      _modeFilter = filters.first;
    }

    final ranked = state.leaderboard(
      gameType: _gameType,
      modeOrSize: _modeFilter,
    );
    final topThree = ranked.take(3).toList();
    final restRanked = ranked.length > 3 ? ranked.sublist(3) : const <GameScore>[];

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Bảng xếp hạng',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: Column(
        children: [
          // Segmented Game Type Switcher
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: _GameTypeSegmentedBar(
              current: _gameType,
              trackColor: softFill,
              activeColor: surface,
              borderColor: borderColor,
              activeText: textPrimary,
              inactiveText: secondaryText,
              isDark: isDark,
              onSelect: (type) {
                setState(() {
                  _gameType = type;
                  _modeFilter =
                      _gameType == GameType.slidingPuzzle ? '3x3' : 'all';
                });
              },
            ),
          ),

          // Mode / Size Pill Filter Bar
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final f = filters[i];
                final active = _modeFilter == f;
                return GestureDetector(
                  onTap: () => setState(() => _modeFilter = f),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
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
                    alignment: Alignment.center,
                    child: Text(
                      _modeLabel(f),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                        color: active ? primaryOnFill : secondaryText,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 10),
          Divider(height: 1, thickness: 1, color: dividerColor),

          // Leaderboard Content
          Expanded(
            child: RefreshIndicator(
              color: primary,
              onRefresh: () =>
                  ref.read(gamesControllerProvider.notifier).loadScores(),
              child: ranked.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 60),
                        EmptyStateView(
                          icon: Icons.emoji_events_outlined,
                          title: 'Chưa có kỷ lục nào',
                          subtitle:
                              'Hoàn thành một ván chơi để ghi tên bạn lên bảng xếp hạng.',
                        ),
                      ],
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(top: 14, bottom: 28),
                      children: [
                        // Top 1-2-3 Podium
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _LeaderboardPodium(
                            topScores: topThree,
                            gameType: _gameType,
                            meId: meId,
                            formatDuration: _formatDuration,
                            isDark: isDark,
                            surface: surface,
                            softFill: softFill,
                            borderColor: borderColor,
                            primary: primary,
                            primaryOnFill: primaryOnFill,
                            textPrimary: textPrimary,
                            secondaryText: secondaryText,
                          ),
                        ),

                        // Remaining Ranks (4+)
                        if (restRanked.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                            child: Text(
                              'THỨ HẠNG TIẾP THEO',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: secondaryText,
                              ),
                            ),
                          ),
                          for (var i = 0; i < restRanked.length; i++) ...[
                            _LeaderboardRankRow(
                              rank: i + 4,
                              item: restRanked[i],
                              gameType: _gameType,
                              isMe: meId != null && restRanked[i].userId == meId,
                              formatDuration: _formatDuration,
                              isDark: isDark,
                              softFill: softFill,
                              primary: primary,
                              textPrimary: textPrimary,
                              secondaryText: secondaryText,
                            ),
                            if (i < restRanked.length - 1)
                              Divider(
                                height: 1,
                                thickness: 1,
                                indent: 64,
                                endIndent: 16,
                                color: dividerColor,
                              ),
                          ],
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GameTypeSegmentedBar extends StatelessWidget {
  final GameType current;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<GameType> onSelect;

  const _GameTypeSegmentedBar({
    required this.current,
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
      (GameType.slidingPuzzle, 'Xếp hình trượt'),
      (GameType.xo, 'Cờ Caro XO'),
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
          final active = current == entry.$1;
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
                    fontSize: 13,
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

class _LeaderboardPodium extends StatelessWidget {
  final List<GameScore> topScores;
  final GameType gameType;
  final String? meId;
  final String Function(int) formatDuration;
  final bool isDark;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color primary;
  final Color primaryOnFill;
  final Color textPrimary;
  final Color secondaryText;

  const _LeaderboardPodium({
    required this.topScores,
    required this.gameType,
    required this.meId,
    required this.formatDuration,
    required this.isDark,
    required this.surface,
    required this.softFill,
    required this.borderColor,
    required this.primary,
    required this.primaryOnFill,
    required this.textPrimary,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    // Sắp xếp thứ tự hiển thị bục: [Hạng 2, Hạng 1, Hạng 3] nếu đủ 3 người
    final slots = <(int rank, GameScore score)>[
      if (topScores.length >= 2) (2, topScores[1]),
      (1, topScores[0]),
      if (topScores.length >= 3) (3, topScores[2]),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: slots.map((slot) {
          final rank = slot.$1;
          final item = slot.$2;
          final isFirst = rank == 1;
          final isMe = meId != null && item.userId == meId;
          final badgeColor = switch (rank) {
            1 => primary,
            2 => AppColors.warmSand,
            _ => AppColors.success,
          };
          final badgeFg = rank == 1
              ? primaryOnFill
              : (isDark ? AppColors.darkBgMain : AppColors.bgWhite);

          final primaryMetric = gameType == GameType.slidingPuzzle
              ? formatDuration(item.durationSeconds)
              : '${item.score} đ';
          final secondaryMetric = gameType == GameType.slidingPuzzle
              ? '${item.score} điểm'
              : formatDuration(item.durationSeconds);

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isFirst) ...[
                    Icon(
                      Icons.emoji_events_rounded,
                      size: 22,
                      color: primary,
                    ),
                    const SizedBox(height: 4),
                  ],
                  Container(
                    width: isFirst ? 44 : 36,
                    height: isFirst ? 44 : 36,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                      border: isMe
                          ? Border.all(color: textPrimary, width: 2)
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '#$rank',
                      style: TextStyle(
                        fontSize: isFirst ? 15 : 13,
                        fontWeight: FontWeight.w800,
                        color: badgeFg,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isMe ? '${item.playerName} (Bạn)' : item.playerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: isFirst ? 13.5 : 12.5,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Chế độ: ${item.modeOrSize} · ${item.movesCount} lượt',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: isFirst ? 10 : 7,
                    ),
                    decoration: BoxDecoration(
                      color: isMe
                          ? primary.withValues(alpha: isDark ? 0.2 : 0.14)
                          : softFill,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isFirst
                            ? primary.withValues(alpha: 0.45)
                            : borderColor,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          primaryMetric,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isFirst ? 15 : 13.5,
                            fontWeight: FontWeight.w800,
                            color: primary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          secondaryMetric,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _LeaderboardRankRow extends StatelessWidget {
  final int rank;
  final GameScore item;
  final GameType gameType;
  final bool isMe;
  final String Function(int) formatDuration;
  final bool isDark;
  final Color softFill;
  final Color primary;
  final Color textPrimary;
  final Color secondaryText;

  const _LeaderboardRankRow({
    required this.rank,
    required this.item,
    required this.gameType,
    required this.isMe,
    required this.formatDuration,
    required this.isDark,
    required this.softFill,
    required this.primary,
    required this.textPrimary,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    final primaryMetric = gameType == GameType.slidingPuzzle
        ? formatDuration(item.durationSeconds)
        : '${item.score} đ';
    final secondaryMetric = gameType == GameType.slidingPuzzle
        ? '${item.score} điểm'
        : formatDuration(item.durationSeconds);

    return Container(
      color: isMe ? primary.withValues(alpha: isDark ? 0.14 : 0.08) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: softFill,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMe ? '${item.playerName} (Bạn)' : item.playerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Chế độ: ${item.modeOrSize} · ${item.movesCount} lượt',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                primaryMetric,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                secondaryMetric,
                style: TextStyle(
                  fontSize: 11,
                  color: secondaryText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}