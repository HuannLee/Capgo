import 'entities/exam.dart';

List<({Exam exam, int daysUntil})> upcomingExams(
  List<Exam> exams, {
  required DateTime now,
}) {
  final ordered = exams.where((exam) => !exam.startsAt.isBefore(now)).toList()
    ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  final today = _calendarDate(now);
  return [
    for (final exam in ordered)
      (
        exam: exam,
        daysUntil: _calendarDate(exam.startsAt).difference(today).inDays,
      ),
  ];
}

DateTime _calendarDate(DateTime time) {
  final local = time.toLocal();
  // Compare date labels without measuring the length of a local day.
  return DateTime.utc(local.year, local.month, local.day);
}
