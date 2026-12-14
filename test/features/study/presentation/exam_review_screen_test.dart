import 'package:capgo/features/study/domain/entities/exam.dart';
import 'package:capgo/features/study/domain/exam_review_plan.dart';
import 'package:capgo/features/study/domain/pomodoro.dart';
import 'package:capgo/features/study/domain/repositories/self_study_repository.dart';
import 'package:capgo/features/study/presentation/providers/self_study_providers.dart';
import 'package:capgo/features/study/presentation/screens/exam_review_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _ReviewStore implements SelfStudyRepository {
  ExamReviewPlan? saved;

  @override
  Future<List<FocusSession>> sessions(String userId) async => [];

  @override
  Future<void> saveSession(String userId, FocusSession session) async {}

  @override
  Future<List<ExamReviewPlan>> plans(String userId) async => [?saved];

  @override
  Future<void> deletePlan(String userId, String examId) async {}
  @override
  Future<void> savePlan(String userId, ExamReviewPlan plan) async {
    expect(userId, 'student');
    saved = plan;
  }
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'previews, validates, saves and restores the selected days in ${brightness.name}',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 690));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final store = _ReviewStore();
        final now = DateTime(2026, 12, 7, 9);
        final testExam = Exam(
          id: 'db',
          courseName: 'Cơ sở dữ liệu',
          startsAt: DateTime(2026, 12, 14, 8),
        );
        final exams = [(exam: testExam, semesterId: 'semester')];
        const details = ExamDetails(topics: 'Khóa chính\nSQL JOIN\nChuẩn hóa');
        Future<void> open({String? initialExamId}) async {
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey(initialExamId),
              overrides: [
                selfStudyRepositoryProvider.overrideWithValue(store),
                reviewBusyProvider(('student', 'semester')).overrideWith(
                  (_) async =>
                      (DateTime day) => const <BusyPeriod>[],
                ),
                reviewExamsProvider('student').overrideWith((_) async => exams),
                reviewExamProfileProvider(
                  (userId: 'student', semesterId: 'semester', examId: 'db'),
                ).overrideWith((_) async => (exam: testExam, details: details)),
              ],
              child: MaterialApp(
                theme: ThemeData(
                  brightness: brightness,
                  splashFactory: InkRipple.splashFactory,
                ),
                home: ExamReviewScreen(
                  userId: 'student',
                  initialExamId: initialExamId,
                  clock: () => now,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await open();
        final apply = find.byKey(const ValueKey('apply-review-plan'));
        expect(tester.widget<FilledButton>(apply).onPressed, isNull);
        await tap(find.byKey(const ValueKey('target-exam')));
        await tap(find.text('Cơ sở dữ liệu · 14/12, 08:00').last);
        await tap(find.text('SQL JOIN'));
        await tap(find.text('Chọn tất cả'));
        await tap(apply);
        await tap(find.byKey(const ValueKey('review-start-date')));
        await tap(find.text('8').last);
        await tap(find.text('OK'));
        expect(find.text('08/12/2026'), findsOneWidget);

        final durationField = find.byType(TextFormField);
        await tester.enterText(durationField, '0');
        await tester.pumpAndSettle();
        expect(find.textContaining('1 đến 1440 phút'), findsOneWidget);
        expect(tester.widget<FilledButton>(apply).onPressed, isNull);
        await tester.enterText(durationField, '25');
        await tester.pumpAndSettle();
        await tap(find.byKey(const ValueKey(('review-day', 2))));
        await tap(find.byKey(const ValueKey(('review-day', 3))));
        await tap(apply);
        expect(find.text('75 phút ôn · 3 chủ đề · 3 buổi'), findsOneWidget);
        expect(store.saved, isNull);
        await tap(find.text('Chỉnh sửa'));
        expect(find.text('08/12/2026'), findsOneWidget);
        expect(
          tester.widget<TextFormField>(durationField).controller?.text ??
              tester.widget<TextFormField>(durationField).initialValue,
          '25',
        );
        await tap(apply);
        await tap(apply);
        expect(find.text('Đã lưu lịch ôn tập.'), findsOneWidget);
        final saved = store.saved!;
        expect(saved.startDate, DateTime(2026, 12, 8));
        expect(saved.days.map((day) => day.day), [
          DateTime(2026, 12, 10),
          DateTime(2026, 12, 11),
          DateTime(2026, 12, 14),
        ]);

        await open(initialExamId: 'db');
        await tap(apply);
        expect(find.text('08/12/2026'), findsOneWidget);
        await tap(apply);
        expect(
          find.text('Đã lưu · 75 phút ôn · 3 chủ đề · 3 buổi'),
          findsOneWidget,
        );
        expect(find.textContaining('Khóa chính'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
