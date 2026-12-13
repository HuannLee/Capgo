import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/game_score.dart';
import '../../domain/usecases/games_usecases.dart';

class GamesState {
  final bool isLoading;
  final List<GameScore> scores;
  final String? errorMessage;

  const GamesState({
    this.isLoading = false,
    this.scores = const [],
    this.errorMessage,
  });

  GamesOverviewStats statsFor(String? userId) =>
      GetLeaderboardUseCase.computeUserStats(scores, userId);

  List<GameScore> leaderboard({
    required GameType gameType,
    String? modeOrSize,
  }) =>
      GetLeaderboardUseCase.filterAndSort(
        scores,
        gameType: gameType,
        modeOrSize: modeOrSize,
      );

  GamesState copyWith({
    bool? isLoading,
    List<GameScore>? scores,
    String? errorMessage,
    bool clearError = false,
  }) {
    return GamesState(
      isLoading: isLoading ?? this.isLoading,
      scores: scores ?? this.scores,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class GamesController extends Notifier<GamesState> {
  @override
  GamesState build() {
    final user = ref.watch(authControllerProvider).user;
    if (user == null || !sl.isRegistered<GetLeaderboardUseCase>()) {
      return const GamesState();
    }
    Future.microtask(
      () => loadScores(
        userId: user.id,
        userEmail: user.email,
        displayName: user.fullName,
      ),
    );
    return const GamesState(isLoading: true);
  }

  Future<void> loadScores({
    String? userId,
    String? userEmail,
    String? displayName,
  }) async {
    final user = ref.read(authControllerProvider).user;
    final uid = userId ?? user?.id;
    if (uid == null || !sl.isRegistered<GetLeaderboardUseCase>()) {
      state = state.copyWith(isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    final res = await sl<GetLeaderboardUseCase>()(
      userId: uid,
      userEmail: userEmail ?? user?.email,
      displayName: displayName ?? user?.fullName,
    );
    res.fold(
      (f) => state = state.copyWith(isLoading: false, errorMessage: f.message),
      (list) => state = state.copyWith(
        isLoading: false,
        scores: list,
        clearError: true,
      ),
    );
  }

  Future<String?> recordScore({
    required GameType gameType,
    required String modeOrSize,
    required int durationSeconds,
    required int movesCount,
    required int score,
    required bool won,
  }) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) {
      return 'Vui lòng đăng nhập để lưu kỷ lục.';
    }
    if (!sl.isRegistered<RecordGameScoreUseCase>()) {
      return 'Dịch vụ lưu điểm chưa sẵn sàng.';
    }
    final res = await sl<RecordGameScoreUseCase>()(
      userId: user.id,
      playerName: user.fullName,
      gameType: gameType,
      modeOrSize: modeOrSize,
      durationSeconds: durationSeconds,
      movesCount: movesCount,
      score: score,
      won: won,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadScores(userId: user.id);
        return null;
      },
    );
  }
}

final gamesControllerProvider = NotifierProvider<GamesController, GamesState>(
  GamesController.new,
);
