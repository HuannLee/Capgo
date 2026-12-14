import 'entities/exam.dart';
import 'pomodoro.dart';

typedef ReviewDay = ({DateTime day, List<String> topics});
typedef BusyPeriod = ({DateTime start, DateTime end});
typedef ReviewSlot = ({String topic, DateTime start, int minutes});
typedef BusyCalendar = Iterable<BusyPeriod> Function(DateTime day);

class ExamReviewPlan {
  const ExamReviewPlan({
    required this.exam,
    required this.minutesPerDay,
    required this.weekdays,
    required this.days,
    this.startDate,
    this.slots = const [],
    this.completed = const {},
    this.reopened = const {},
    this.windowStart = 420,
    this.windowEnd = 1320,
    this.durations = const {},
  });
  static const topicMinutes = 25;
  final Exam exam;
  final int minutesPerDay, windowStart, windowEnd;
  final Set<int> weekdays;
  final List<ReviewDay> days;
  final DateTime? startDate;
  final List<ReviewSlot> slots;
  final Set<String> completed, reopened;
  final Map<String, int> durations;

  List<String> get topics =>
      {...days.expand((d) => d.topics), ...completed, ...reopened}.toList();
  int minutes(String title) => durations[title] ?? topicMinutes;
  ExamReviewPlan toggle(String title, bool done) {
    final next = {...completed};
    final open = {...reopened};
    if (done) {
      next.add(title);
      open.remove(title);
    } else {
      next.remove(title);
      open.add(title);
    }
    return ExamReviewPlan(
      exam: exam,
      minutesPerDay: minutesPerDay,
      weekdays: weekdays,
      days: days,
      startDate: startDate,
      slots: slots,
      completed: next,
      reopened: open,
      windowStart: windowStart,
      windowEnd: windowEnd,
      durations: durations,
    );
  }

  static List<String> subjects(ExamDetails details) {
    final titles = ExamChecklistItem.fromLines(
      details.topics ?? '',
    ).map((e) => e.title).toSet();
    if (titles.isEmpty) titles.addAll(details.checklist.map((e) => e.title));
    return titles.toList();
  }

  static ExamReviewPlan build({
    required ExamProfile profile,
    required DateTime now,
    required int minutesPerDay,
    required Set<int> weekdays,
    DateTime? startDate,
    int windowStart = 420,
    int windowEnd = 1320,
    Map<String, int> durations = const {},
    ExamReviewPlan? previous,
    BusyCalendar? busy,
    List<ExamReviewPlan> others = const [],
  }) {
    final exam = profile.exam;
    final examStart = exam.startsAt.toLocal();
    if (!examStart.isAfter(now)) {
      throw const FormatException('Kỳ thi đã bắt đầu.');
    }
    final all = subjects(profile.details);
    if (all.isEmpty) {
      throw const FormatException(
        'Kỳ thi chưa có chủ đề ôn tập. Bổ sung trong danh sách kiểm tra.',
      );
    }
    final done = {
      ...?previous?.completed,
      for (final item in profile.details.checklist)
        if (item.completed &&
            all.contains(item.title) &&
            !(previous?.reopened.contains(item.title) ?? false))
          item.title,
    };
    final lengths = {
      ...?previous?.durations,
      ...durations,
      for (final s in previous?.slots ?? const <ReviewSlot>[])
        if (done.contains(s.topic)) s.topic: s.minutes,
    };
    int length(String t) => lengths[t] ?? topicMinutes;
    if (minutesPerDay < 1 ||
        minutesPerDay > 1440 ||
        weekdays.isEmpty ||
        windowStart < 0 ||
        windowEnd > 1440 ||
        windowStart >= windowEnd ||
        lengths.values.any((m) => m < 1 || m > 1440)) {
      throw const FormatException(
        'Chọn ngày, khung giờ hợp lệ và từ 1 đến 1440 phút.',
      );
    }
    final today = studyDay(now), examDay = studyDay(examStart);
    final first = startDate == null ? today : studyDay(startDate);
    if (first.isBefore(today) || first.isAfter(examDay)) {
      throw const FormatException('Chọn ngày bắt đầu từ hôm nay đến ngày thi.');
    }
    final pending = all.where((t) => !done.contains(t)).toList();
    final count = pending.length;
    final slots = <ReviewSlot>[
      for (final slot in previous?.slots ?? const <ReviewSlot>[])
        if (done.contains(slot.topic)) slot,
    ];
    final occupied = others
        .where((p) => p.exam.id != exam.id)
        .expand((p) => p.slots);
    for (
      var day = first;
      !day.isAfter(examDay) && pending.isNotEmpty;
      day = shiftStudyDay(day, 1)
    ) {
      if (!weekdays.contains(day.weekday)) continue;
      DateTime at(int m) => DateTime(day.year, day.month, day.day, 0, m);
      var cursor = at(windowStart);
      if (cursor.isBefore(now)) {
        cursor = at(
          now.hour * 60 +
              now.minute +
              (now.second + now.millisecond + now.microsecond > 0 ? 1 : 0),
        );
      }
      final stop = at(windowEnd).isBefore(examStart)
          ? at(windowEnd)
          : examStart;
      var remaining = minutesPerDay;
      final blocks = <BusyPeriod>[...?busy?.call(day)];
      for (final s in [...occupied, ...slots]) {
        if (studyDay(s.start) != day) continue;
        remaining -= s.minutes;
        blocks.add((
          start: s.start,
          end: s.start.add(Duration(minutes: s.minutes)),
        ));
      }
      blocks.add((start: stop, end: stop));
      blocks.sort((a, b) => a.start.compareTo(b.start));
      for (final block in blocks) {
        if (!cursor.isBefore(stop) || pending.isEmpty || remaining <= 0) break;
        final until = block.start.isBefore(stop) ? block.start : stop;
        while (cursor.isBefore(until)) {
          final gap = until.difference(cursor).inMinutes;
          final i = pending.indexWhere(
            (t) => length(t) <= remaining && length(t) <= gap,
          );
          if (i < 0) break;
          final title = pending.removeAt(i), duration = length(title);
          slots.add((topic: title, start: cursor, minutes: duration));
          remaining -= duration;
          cursor = cursor.add(Duration(minutes: duration));
        }
        if (block.end.isAfter(cursor)) cursor = block.end;
      }
    }
    if (pending.isNotEmpty) {
      throw FormatException(
        'Xếp được ${count - pending.length}/$count chủ đề. Còn ${pending.length} chủ đề · ${pending.fold<int>(0, (n, t) => n + length(t))} phút. Hãy thêm ngày, mở rộng giờ rảnh hoặc tăng giới hạn.',
      );
    }
    slots.sort((a, b) => a.start.compareTo(b.start));
    final grouped = <DateTime, List<String>>{};
    for (final s in slots) {
      (grouped[studyDay(s.start)] ??= []).add(s.topic);
    }
    if (grouped.isEmpty) grouped[first] = [];
    return ExamReviewPlan(
      exam: exam,
      minutesPerDay: minutesPerDay,
      weekdays: Set.unmodifiable(weekdays),
      days: [for (final e in grouped.entries) (day: e.key, topics: e.value)],
      startDate: first,
      slots: slots,
      completed: done,
      reopened: previous?.reopened.intersection(all.toSet()) ?? {},
      durations: lengths,
      windowStart: windowStart,
      windowEnd: windowEnd,
    );
  }
}
