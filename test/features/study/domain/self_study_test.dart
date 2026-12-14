import 'package:capgo/features/study/domain/entities/exam.dart';
import 'package:capgo/features/study/domain/exam_review_plan.dart';
import 'package:capgo/features/study/domain/pomodoro.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Tránh xung đột, tiếp giáp, thời lượng riêng và giữ hoàn thành', () {
    final now = DateTime(2027, 3, 1, 8);
    final exam = Exam(
      id: 'a',
      courseName: 'SQL',
      startsAt: DateTime(2027, 3, 1, 10),
    );
    ExamReviewPlan build({ExamReviewPlan? previous, int limit = 60}) =>
        ExamReviewPlan.build(
          profile: (
            exam: exam,
            details: const ExamDetails(
              topics: 'A\nB\nC',
              checklist: [ExamChecklistItem(title: 'C', completed: true)],
            ),
          ),
          now: now,
          minutesPerDay: limit,
          weekdays: {1},
          windowStart: 480,
          windowEnd: 720,
          durations: {'A': 20, 'B': 35},
          previous: previous,
          busy: (_) => [
            (
              start: now.add(const Duration(minutes: 20)),
              end: now.add(const Duration(minutes: 80)),
            ),
          ],
        );
    final p = build();
    expect(p.slots.map((s) => s.minutes), [20, 35]);
    expect(p.slots.last.start, DateTime(2027, 3, 1, 9, 20));
    expect(p.completed, contains('C'));
    final next = build(previous: p.toggle('A', true));
    expect(next.completed, containsAll(['A', 'C']));
    expect(next.slots.where((s) => s.topic == 'A'), hasLength(1));
    expect(
      () => build(limit: 50),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'phút',
          contains('35 phút'),
        ),
      ),
    );
  });

  late DateTime now;
  late PomodoroTimer timer;

  setUp(() {
    now = DateTime(2026, 12, 7, 9);
    timer = PomodoroTimer(clock: () => now);
  });

  test('pause freezes remaining time and resume sets a new deadline', () {
    timer.start();
    now = now.add(const Duration(minutes: 7));
    expect(timer.pause(), isNull);
    now = now.add(const Duration(hours: 1));
    expect(timer.remaining, const Duration(minutes: 18));
    timer.resume();
    now = now.add(const Duration(minutes: 3));
    expect(timer.remaining, const Duration(minutes: 15));
    final session = timer.finish()!;
    expect(session.intervals, hasLength(2));
    expect(FocusStatistics([session]).on(now), const Duration(minutes: 10));
  });

  test(
    'returning after expiry caps focus at the deadline and finishes once',
    () {
      final started = now;
      timer.start();
      now = now.add(const Duration(minutes: 40));
      expect(timer.remaining, Duration.zero);
      final session = timer.reconcile()!;
      expect(
        session.intervals.single.end,
        started.add(const Duration(minutes: 25)),
      );
      expect(timer.reconcile(), isNull);
      expect(timer.finish(), isNull);
    },
  );

  test('statistics exclude breaks and split focused time at midnight', () {
    now = DateTime(2026, 12, 7, 23, 57);
    timer.start();
    now = now.add(const Duration(minutes: 5));
    final session = timer.finish()!;
    timer.select(PomodoroMode.shortBreak);
    timer.start();
    now = now.add(const Duration(minutes: 6));
    expect(timer.reconcile(), isNull);
    timer.select(PomodoroMode.longBreak);
    timer.start();
    now = now.add(const Duration(minutes: 1));
    expect(timer.finish(), isNull);
    final stats = FocusStatistics([session]);
    expect(stats.on(DateTime(2026, 12, 7)), const Duration(minutes: 3));
    expect(stats.on(now), const Duration(minutes: 2));
    expect(stats.streak(now), 2);
  });

  final exam = Exam(
    id: 'exam',
    courseName: 'Toán',
    startsAt: DateTime(2026, 12, 11, 8),
  );
  const details = ExamDetails(
    topics: 'Ma trận\n\n Định thức \nKhông gian vector',
  );
  test('plan allocates topics only on selected days before the exam', () {
    final plan = ExamReviewPlan.build(
      profile: (exam: exam, details: details),
      now: now,
      minutesPerDay: 50,
      weekdays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
    );
    expect(plan.days.map((day) => day.day), [
      DateTime(2026, 12, 7),
      DateTime(2026, 12, 9),
    ]);
    expect(plan.days.first.topics, ['Ma trận', 'Định thức']);
    expect(plan.days.last.topics, ['Không gian vector']);
  });

  test('exam-day capacity ends at the exam start time', () {
    ExamReviewPlan build(int minute) => ExamReviewPlan.build(
      profile: (exam: exam, details: const ExamDetails(topics: 'Ma trận')),
      now: DateTime(2026, 12, 11, 7, minute),
      minutesPerDay: 50,
      weekdays: {DateTime.friday},
    );
    expect(build(30).days.single.day, DateTime(2026, 12, 11));
    expect(() => build(40), throwsFormatException);
  });

  test('plan reports missing topics and insufficient time', () {
    ExamReviewPlan build(ExamDetails details) => ExamReviewPlan.build(
      profile: (exam: exam, details: details),
      now: now,
      minutesPerDay: 50,
      weekdays: {DateTime.monday},
    );
    expect(
      () => build(const ExamDetails()),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('chưa có chủ đề'),
        ),
      ),
    );
    expect(
      () => build(details),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('2/3'),
        ),
      ),
    );
  });
}
