import 'package:fpdart/fpdart.dart' show right;
import 'package:capgo/features/study/presentation/providers/study_deadline_providers.dart';
import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:capgo/features/study/domain/entities/exam.dart';
import 'package:capgo/features/study/domain/exam_review_plan.dart';
import 'package:capgo/features/study/domain/flashcards.dart';
import 'package:capgo/features/study/domain/pomodoro.dart';
import 'package:capgo/features/study/domain/repositories/self_study_repository.dart';
import 'package:capgo/features/study/domain/repositories/study_goal_repository.dart';
import 'package:capgo/features/study/presentation/providers/practice_providers.dart';
import 'package:capgo/features/study/presentation/providers/self_study_providers.dart';
import 'package:capgo/features/study/presentation/screens/pomodoro_screen.dart';
import 'package:capgo/features/study/presentation/screens/self_study_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _AuthController extends AuthController {
  @override
  AuthState build() => const AuthState(
    user: UserProfile(
      id: 'student',
      fullName: 'An',
      username: 'an',
      email: 'an@example.com',
      studentId: '',
      className: '',
      university: '',
    ),
  );
}

class _StudyRepository implements SelfStudyRepository {
  final stored = <FocusSession>[];
  final reviewPlans = <ExamReviewPlan>[];

  @override
  Future<void> saveSession(String userId, FocusSession session) async {
    expect(userId, 'student');
    stored.add(session);
  }

  @override
  Future<List<FocusSession>> sessions(String userId) async => List.of(stored);

  @override
  Future<List<ExamReviewPlan>> plans(String userId) async => reviewPlans;

  @override
  Future<void> deletePlan(String userId, String examId) async {}
  @override
  Future<void> savePlan(String userId, ExamReviewPlan plan) async {}
}

class _GoalStore implements StudyGoalRepository {
  final data = <String, List<String>>{};

  @override
  Future<StudyBoard> goals(String userId) async => StudyBoard(
    goals: [
      for (final title in data[userId] ?? <String>[])
        StudyTask('g:1', title, DateTime.now()),
    ],
  );
  @override
  Future<void> pin(String user, String key, bool value) async {}
  @override
  Future<void> complete(String user, String id, bool value) async {}
  @override
  Future<void> remove(String user, String id) async {}
  @override
  Future<void> target(String user, int minutes) async {}

  @override
  Future<void> addGoal(
    String userId,
    String title, {
    String? id,
    DateTime? due,
  }) async {
    (data[userId] ??= []).add(title);
  }
}

void main() {
  testWidgets(
    'Pomodoro runs without DND and releases its request after focus',
    (tester) async {
      final previousPlatform = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        var granted = false;
        final quiet = <bool>[];
        const policy = MethodChannel('capgo/pomodoro_policy');
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(policy, (call) async {
          if (call.method == 'hasAccess') return granted;
          if (call.method == 'setQuiet') quiet.add(call.arguments as bool);
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(policy, null));

        var now = DateTime(2026, 12, 12, 9);
        final store = _StudyRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              courseChoicesProvider(
                'student',
              ).overrideWith((_) async => <String, String>{}),
              studyDeadlinesProvider(
                'student',
              ).overrideWith((_) async => right([])),
              personalQuizzesProvider('student').overrideWith((_) async => []),
              quizRecordsProvider('student').overrideWith((_) async => []),
              selfStudyRepositoryProvider.overrideWithValue(store),
            ],
            child: MaterialApp(
              theme: ThemeData(splashFactory: InkRipple.splashFactory),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.5)),
                child: child!,
              ),
              home: PomodoroScreen(userId: 'student', clock: () => now),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> tap(String label) async {
          final item = find.text(label);
          await tester.ensureVisible(item);
          await tester.tap(item);
          await tester.pumpAndSettle();
        }

        await tap('Bắt đầu');
        expect(quiet, isEmpty);
        now = now.add(const Duration(seconds: 5));
        await tap('Kết thúc');
        expect(store.stored, hasLength(1));

        granted = true;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(quiet, [false]);
        await tap('Không làm phiền');
        await tap('Bắt đầu');
        expect(quiet.last, isTrue);
        now = now.add(const Duration(minutes: 28));
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(quiet.last, isFalse);
        expect(store.stored, hasLength(2));
        expect(
          store.stored.last.intervals.single.end.difference(
            store.stored.last.intervals.single.start,
          ),
          const Duration(minutes: 25),
        );
      } finally {
        // The widget binding verifies foundation debug flags before tearDown.
        debugDefaultTargetPlatformOverride = previousPlatform;
      }
    },
  );

  testWidgets('resume after expiry saves once and refreshes the overview', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = _StudyRepository();
    var now = DateTime.now();
    // Keep this test inside the current reporting week even near midnight.
    now = DateTime(now.year, now.month, now.day, 12);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          courseChoicesProvider(
            'student',
          ).overrideWith((_) async => <String, String>{}),
          studyDeadlinesProvider(
            'student',
          ).overrideWith((_) async => right([])),
          personalQuizzesProvider('student').overrideWith((_) async => []),
          quizRecordsProvider('student').overrideWith((_) async => []),
          studyGoalRepositoryProvider.overrideWithValue(_GoalStore()),
          flashcardDecksProvider('student').overrideWith((_) async => []),
          authControllerProvider.overrideWith(_AuthController.new),
          selfStudyRepositoryProvider.overrideWithValue(store),
          reviewExamsProvider(
            'student',
          ).overrideWith((_) async => <ReviewExam>[]),
        ],
        child: MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: Column(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => PomodoroScreen(
                            userId: 'student',
                            clock: () => now,
                          ),
                        ),
                      ),
                      child: const Text('Mở đồng hồ'),
                    ),
                    const Expanded(child: SelfStudyScreen(userId: 'student')),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('0 phút'), findsOneWidget);
    expect(find.text('Chưa có mục tiêu tự học.'), findsOneWidget);
    expect(find.text('+ Thêm'), findsOneWidget);
    expect(find.textContaining('TUẦN '), findsOneWidget);

    await tester.tap(find.text('Mở đồng hồ'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bắt đầu'));
    await tester.tap(find.text('Bắt đầu'));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = now.add(const Duration(minutes: 30));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('00:00'), findsOneWidget);
    expect(store.stored, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    expect(store.stored, hasLength(1));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Chưa có phiên học trong khoảng này.'), findsNothing);
    expect(find.text('25 phút'), findsOneWidget);

    final report = find.byKey(const ValueKey('overview-report'));
    await tester.ensureVisible(report);
    await tester.tap(report);
    await tester.pumpAndSettle();
    expect(find.text('Tổng tập trung · 25 phút 0 giây'), findsOneWidget);
    expect(find.text('Nhịp học trong tuần'), findsOneWidget);
    for (final label in ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Tháng này'));
    await tester.pumpAndSettle();
    expect(find.text('Tổng tập trung · 25 phút 0 giây'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'compact overview opens the assigned tools in ${brightness.name}',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 600));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final today = studyDay(DateTime.now());
        final exam = Exam(
          id: 'planned',
          courseName: 'Cơ sở dữ liệu',
          startsAt: shiftStudyDay(today, 2),
        );
        final goals = _GoalStore();
        final store = _StudyRepository();
        final content = FlashcardContent(
          front: 'Matrix',
          back: 'Array',
          tags: [],
          difficulty: FlashcardDifficulty.easy,
        );
        final decks = [
          FlashcardDeck(
            id: 'deck',
            title: 'Toán',
            rememberedDays: {},
            cards: [
              StudyFlashcard(id: 'due', content: content, nextReview: today),
              StudyFlashcard(
                id: 'future',
                content: content,
                nextReview: shiftStudyDay(today, 5),
              ),
            ],
          ),
        ];
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              courseChoicesProvider(
                'student',
              ).overrideWith((_) async => <String, String>{}),
              studyDeadlinesProvider(
                'student',
              ).overrideWith((_) async => right([])),
              personalQuizzesProvider('student').overrideWith((_) async => []),
              quizRecordsProvider('student').overrideWith((_) async => []),
              authControllerProvider.overrideWith(_AuthController.new),
              studyGoalRepositoryProvider.overrideWithValue(goals),
              selfStudyRepositoryProvider.overrideWithValue(store),
              flashcardDecksProvider(
                'student',
              ).overrideWith((_) async => decks),
              reviewExamsProvider('student').overrideWith(
                (_) async => [(exam: exam, semesterId: 'semester')],
              ),
              quizQuestionsProvider.overrideWith((_) async => []),
            ],
            child: MaterialApp(
              theme: ThemeData(
                brightness: brightness,
                splashFactory: InkRipple.splashFactory,
              ),
              home: const SelfStudyScreen(userId: 'student'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        Future<void> tap(String label) async {
          final target = find.text(label).last;
          await tester.ensureVisible(target);
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        expect(find.text('Ưu tiên hôm nay'), findsOneWidget);
        await tap('+ Thêm');
        await tap('Lưu mục tiêu');
        expect(find.text('Nhập tên mục tiêu.'), findsOneWidget);
        await tester.enterText(find.byType(TextFormField), 'Luyện truy vấn');
        await tap('Lưu mục tiêu');
        expect((await goals.goals('student')).goals.map((g) => g.title), [
          'Luyện truy vấn',
        ]);
        expect((await goals.goals('other')).goals, isEmpty);
        await tap('Bắt đầu');
        expect(find.text('Luyện truy vấn'), findsOneWidget);
        expect(find.text('Bắt đầu'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        for (final (label, title) in [
          ('Pomodoro', 'Phiên tập trung'),
          ('Kế hoạch ôn', 'Lập kế hoạch ôn tập'),
          ('Flashcard', 'Thư viện Flashcard'),
          ('Quiz', 'Quiz trắc nghiệm'),
        ]) {
          await tap(label);
          expect(find.text(title), findsOneWidget);
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
        expect(find.text('1 thẻ đến hạn'), findsOneWidget);
        await tap('Xem báo cáo ›');
        expect(find.text('Nhịp học trong tuần'), findsOneWidget);
        expect(find.text('Báo cáo tập trung'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final brightness in Brightness.values) {
    testWidgets('Pomodoro controls on a small ${brightness.name} screen', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 520));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var now = DateTime(2026, 12, 12, 9);
      final store = _StudyRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            courseChoicesProvider(
              'student',
            ).overrideWith((_) async => <String, String>{}),
            studyDeadlinesProvider(
              'student',
            ).overrideWith((_) async => right([])),
            personalQuizzesProvider('student').overrideWith((_) async => []),
            quizRecordsProvider('student').overrideWith((_) async => []),
            selfStudyRepositoryProvider.overrideWithValue(store),
          ],
          child: MaterialApp(
            theme: ThemeData(
              brightness: brightness,
              splashFactory: InkRipple.splashFactory,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: PomodoroScreen(userId: 'student', clock: () => now),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> tap(String label) async {
        final control = find.text(label);
        await tester.scrollUntilVisible(control.hitTestable(), 90);
        await tester.pumpAndSettle();
        expect(control.hitTestable(), findsOneWidget);
        await tester.tap(control);
        await tester.pumpAndSettle();
      }

      for (final mode in ['Tập trung', 'Nghỉ ngắn', 'Nghỉ dài']) {
        await tester.drag(find.byType(ListView), const Offset(0, 900));
        await tester.pumpAndSettle();
        await tap(mode);
        await tap('Bắt đầu');
        now = now.add(const Duration(seconds: 10));
        await tap('Tạm dừng');
        now = now.add(const Duration(minutes: 2));
        await tap('Tiếp tục');
        now = now.add(const Duration(seconds: 5));
        await tap('Kết thúc');
      }

      final session = store.stored.single;
      expect(session.intervals, hasLength(2));
      expect(
        session.intervals.map(
          (interval) => interval.end.difference(interval.start),
        ),
        [const Duration(seconds: 10), const Duration(seconds: 5)],
      );
      await tester.scrollUntilVisible(find.text('Âm thanh mưa nhẹ'), 100);
      expect(find.byType(SwitchListTile).first, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'vertical focus bars use the selected period in ${brightness.name}',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 520));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final now = DateTime.now();
        final one = DateTime(now.year, now.month - 1, 14);
        final two = DateTime(now.year, now.month - 1, 15);
        final store = _StudyRepository()
          ..stored.addAll([
            FocusSession('one', [
              (start: one, end: one.add(const Duration(minutes: 20))),
            ]),
            FocusSession('two', [
              (start: two, end: two.add(const Duration(minutes: 40))),
            ]),
          ]);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              courseChoicesProvider(
                'student',
              ).overrideWith((_) async => <String, String>{}),
              studyDeadlinesProvider(
                'student',
              ).overrideWith((_) async => right([])),
              personalQuizzesProvider('student').overrideWith((_) async => []),
              quizRecordsProvider('student').overrideWith((_) async => []),
              selfStudyRepositoryProvider.overrideWithValue(store),
            ],
            child: MaterialApp(
              theme: ThemeData(
                brightness: brightness,
                splashFactory: InkRipple.splashFactory,
              ),
              home: const FocusReportScreen(userId: 'student'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Nhịp học trong tuần'), findsOneWidget);
        expect(find.text('T2'), findsOneWidget);
        expect(find.text('CN'), findsOneWidget);
        expect(find.text('0 phút'), findsOneWidget);
        expect(
          find.text('Chưa có phiên học trong khoảng này.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Tháng này'));
        await tester.pumpAndSettle();
        expect(find.text('0 phút'), findsOneWidget);
        await tester.tap(find.byTooltip('Kỳ trước'));
        await tester.pumpAndSettle();
        expect(find.text('Tổng tập trung · 1 giờ 0 phút'), findsOneWidget);
        expect(find.text('2 ngày có phiên tập trung'), findsOneWidget);
        double height(DateTime date) =>
            tester.getSize(find.byKey(ValueKey(('focus-bar', date)))).height;
        expect(height(one), closeTo(height(two) / 2, 0.01));
        expect(height(two), greaterThan(0));
        await tester.tap(find.byTooltip('Kỳ sau'));
        await tester.pumpAndSettle();
        expect(find.text('0 phút'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
