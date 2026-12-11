import 'dart:math' as math;

import 'entities/exam.dart';
import 'pomodoro.dart';

typedef ReviewDay = ({DateTime day, List<String> topics});

class ExamReviewPlan {
  const ExamReviewPlan({
    required this.exam,
    required this.minutesPerDay,
    required this.weekdays,
    required this.days,
    this.startDate,
  });

  static const topicMinutes = 25;
  final Exam exam;
  final int minutesPerDay;
  final Set<int> weekdays;
  final List<ReviewDay> days;
  final DateTime? startDate;

  static ExamReviewPlan build({
    required ExamProfile profile,
    required DateTime now,
    required int minutesPerDay,
    required Set<int> weekdays,
    DateTime? startDate,
  }) {
    final topics = ExamChecklistItem.fromLines(
      profile.details.topics ?? '',
    ).map((item) => item.title).toList();
    if (topics.isEmpty) {
      throw const FormatException('Kỳ thi chưa có chủ đề ôn tập.');
    }
    final slots = minutesPerDay ~/ topicMinutes;
    if (slots < 1 || minutesPerDay > 1440 || weekdays.isEmpty) {
      throw const FormatException(
        'Chọn ngày học và nhập từ 25 đến 1440 phút mỗi ngày.',
      );
    }
    final today = studyDay(now);
    final examStart = profile.exam.startsAt.toLocal();
    final examDay = studyDay(examStart);
    final firstDay = startDate == null ? today : studyDay(startDate);
    if (firstDay.isBefore(today) || firstDay.isAfter(examDay)) {
      throw const FormatException('Chọn ngày bắt đầu từ hôm nay đến ngày thi.');
    }
    final days = <ReviewDay>[];
    var assigned = 0;
    for (
      var day = firstDay;
      !day.isAfter(examDay) && assigned < topics.length;
      day = shiftStudyDay(day, 1)
    ) {
      if (!weekdays.contains(day.weekday)) continue;
      final windowStart = day == today ? now : day;
      final windowEnd = day == examDay ? examStart : shiftStudyDay(day, 1);
      final available =
          windowEnd.difference(windowStart).inMinutes ~/ topicMinutes;
      if (available <= 0) continue;
      final dailyTopics = topics
          .skip(assigned)
          .take(math.min(slots, available))
          .toList();
      days.add((day: day, topics: dailyTopics));
      assigned += dailyTopics.length;
    }
    if (assigned < topics.length) {
      throw FormatException(
        'Lịch đã chọn chỉ đủ cho $assigned/${topics.length} chủ đề trước giờ thi.',
      );
    }
    return ExamReviewPlan(
      exam: profile.exam,
      minutesPerDay: minutesPerDay,
      weekdays: Set.unmodifiable(weekdays),
      days: days,
      startDate: firstDay,
    );
  }
}
