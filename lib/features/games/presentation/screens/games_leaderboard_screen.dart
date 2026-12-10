import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/game_score.dart';
import '../controllers/games_controller.dart';

/// Màn hình 07.02 - Bảng xếp hạng Minigame từ `game_scores`.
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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

    return Scaffold(
      appBar: AppBar(title: const Text('Bảng xếp hạng')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: SegmentedButton<GameType>(
              segments: const [
                ButtonSegment(
                  value: GameType.slidingPuzzle,
                  label: Text('Xếp hình trượt'),
                ),
                ButtonSegment(
                  value: GameType.xo,
                  label: Text('Cờ Caro XO'),
                ),
              ],
              selected: {_gameType},
              onSelectionChanged: (s) {
                setState(() {
                  _gameType = s.first;
                  _modeFilter = _gameType == GameType.slidingPuzzle
                      ? '3x3'
                      : 'all';
                });
              },
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final f = filters[i];
                final label = switch (f) {
                  'all' => 'Tất cả',
                  'hard' => 'AI Khó',
                  'medium' => 'AI Vừa',
                  'easy' => 'AI Dễ',
                  '2p' => '2 người',
                  _ => f,
                };
                return ChoiceChip(
                  label: Text(label),
                  selected: _modeFilter == f,
                  onSelected: (_) => setState(() => _modeFilter = f),
                );
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(gamesControllerProvider.notifier).loadScores(),
              child: ranked.isEmpty
                  ? ListView(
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
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: ranked.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final item = ranked[i];
                        final isMe = meId != null && item.userId == meId;
                        final medalColor = switch (i) {
                          0 => AppColors.primary,
                          1 => AppColors.warmSand,
                          2 => AppColors.success,
                          _ => isDark
                              ? AppColors.darkSurfaceElevated
                              : AppColors.bgSoft,
                        };
                        return PaperCard(
                          backgroundColor: isMe
                              ? (isDark
                                  ? AppColors.darkSurfaceElevated
                                  : AppColors.bgWarm)
                              : null,
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 17,
                                backgroundColor: medalColor,
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: i < 3
                                        ? Colors.white
                                        : (isDark
                                            ? AppColors.darkTextPrimary
                                            : AppColors.textPrimary),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isMe
                                          ? '${item.playerName} (Bạn)'
                                          : item.playerName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Chế độ: ${item.modeOrSize} · ${item.movesCount} lượt',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    _gameType == GameType.slidingPuzzle
                                        ? _formatDuration(item.durationSeconds)
                                        : '${item.score} đ',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? AppColors.darkPrimary
                                          : AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    _gameType == GameType.slidingPuzzle
                                        ? '${item.score} điểm'
                                        : _formatDuration(item.durationSeconds),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
