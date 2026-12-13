import 'package:fpdart/fpdart.dart' show Either, Unit;

import '../../../core/errors/failures.dart';

enum DeadlineStatus {
  todo,
  inProgress,
  submitted,
  overdue;

  static DeadlineStatus fromStorage(String value) => switch (value) {
    'todo' => todo,
    'in_progress' => inProgress,
    'submitted' => submitted,
    'overdue' => overdue,
    _ => throw FormatException('Unknown deadline status', value),
  };
}

class StudyDeadline {
  const StudyDeadline({
    required this.id,
    required this.title,
    required this.courseName,
    required this.dueAt,
    required this.status,
    this.courseId,
    this.description,
    this.instructorFileUrl,
    this.instructorFilePath,
    this.submissionName,
    this.submissionPath,
    this.submissionUrl,
  });

  final String id;
  final String title;
  final String courseName;
  final DateTime dueAt;
  final DeadlineStatus status;
  final String? courseId;
  final String? description;
  final String? instructorFileUrl;
  final String? instructorFilePath;
  final String? submissionName;
  final String? submissionPath;
  final String? submissionUrl;

  DeadlineStatus statusAt(DateTime now) {
    if (status == DeadlineStatus.submitted) return status;
    return now.isAfter(dueAt) ? DeadlineStatus.overdue : status;
  }
}

class DeadlineWeek {
  DeadlineWeek.containing(DateTime date) : start = _monday(date.toLocal());

  final DateTime start;

  DateTime get sunday => _day(6);
  DateTime get _nextMonday => _day(7);

  DeadlineWeek shift(int weeks) => DeadlineWeek.containing(_day(7 * weeks));

  bool contains(DateTime dueAt) =>
      !dueAt.isBefore(start) && dueAt.isBefore(_nextMonday);

  DateTime _day(int offset) =>
      DateTime(start.year, start.month, start.day + offset);

  static DateTime _monday(DateTime date) => DateTime(
    date.year,
    date.month,
    date.day - date.weekday + DateTime.monday,
  );
}

List<StudyDeadline> filterDeadlines(
  Iterable<StudyDeadline> deadlines, {
  required DateTime now,
  DeadlineWeek? week,
  String query = '',
  DeadlineStatus? status,
}) {
  final search = query.trim().toLowerCase();
  return deadlines.where((deadline) {
    return (week == null || week.contains(deadline.dueAt)) &&
        deadline.title.toLowerCase().contains(search) &&
        (status == null || deadline.statusAt(now) == status);
  }).toList()..sort((a, b) => a.dueAt.compareTo(b.dueAt));
}

abstract interface class DeadlineRepository {
  Future<Either<Failure, List<StudyDeadline>>> list(String userId);
  Future<Either<Failure, StudyDeadline>> find(String userId, String deadlineId);
  Future<Either<Failure, Unit>> submit(
    String userId,
    String deadlineId,
    SubmissionFile file,
  );
}

class SubmissionFile {
  const SubmissionFile({required this.name, required this.path});

  final String name;
  final String path;
}
