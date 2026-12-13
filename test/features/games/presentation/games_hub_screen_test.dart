import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/features/games/domain/entities/game_score.dart';
import 'package:capgo/features/games/presentation/controllers/games_controller.dart';
import 'package:capgo/features/games/presentation/screens/games_hub_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGamesController extends GamesController {
  final GamesState _initial;
  _FakeGamesController(this._initial);

  @override
  GamesState build() => _initial;
}

void main() {
  testWidgets('GamesHubScreen renders both minigames, leaderboard, and rules in Light Mode',
      (tester) async {
    final now = DateTime(2026, 12, 11);
    final fakeState = GamesState(
      scores: [
        GameScore(
          id: 'g1',
          userId: 'u1',
          playerName: 'Quang Duy',
          gameType: GameType.slidingPuzzle,
          modeOrSize: '3x3',
          durationSeconds: 32,
          movesCount: 24,
          score: 800,
          won: true,
          updatedAt: now,
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gamesControllerProvider.overrideWith(() => _FakeGamesController(fakeState)),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const GamesHubScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Giải trí'), findsOneWidget);
    expect(find.text('Your break. Your pace.'), findsOneWidget);
    expect(find.text('Bảng xếp hạng'), findsOneWidget);
    expect(find.text('Luật chơi & Điểm'), findsOneWidget);
    expect(find.text('Cờ Caro (XO) · 3 × 3'), findsOneWidget);
    expect(find.text('Xếp hình trượt (Sliding Puzzle)'), findsOneWidget);
  });

  testWidgets('GamesHubScreen renders properly in Dark Mode', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gamesControllerProvider.overrideWith(
            () => _FakeGamesController(const GamesState()),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const GamesHubScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Cờ Caro (XO) · 3 × 3'), findsOneWidget);
    expect(find.text('Xếp hình trượt (Sliding Puzzle)'), findsOneWidget);
  });
}
