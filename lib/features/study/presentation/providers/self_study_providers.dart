import '../../domain/exam_review_plan.dart';
import 'study_schedule_providers.dart';
import '../../data/review_calendar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../data/sqlite_self_study_repository.dart';
import '../../data/sqlite_study_goal_repository.dart';
import '../../domain/entities/exam.dart';
import '../../domain/repositories/exam_repository.dart';
import '../../domain/repositories/self_study_repository.dart';
import '../../domain/repositories/study_goal_repository.dart';
import '../../domain/repositories/semester_repository.dart';

final selfStudyRepositoryProvider = Provider<SelfStudyRepository>(
  (_) => SqliteSelfStudyRepository(sl()),
);

final studyGoalRepositoryProvider = Provider<StudyGoalRepository>(
  (_) => SqliteStudyGoalRepository(sl()),
);

final studyGoalsProvider = FutureProvider.autoDispose.family(
  (ref, String userId) => ref.watch(studyGoalRepositoryProvider).goals(userId),
);

final focusSessionsProvider = FutureProvider.autoDispose.family(
  (ref, String userId) =>
      ref.watch(selfStudyRepositoryProvider).sessions(userId),
);

final reviewPlansProvider = FutureProvider.autoDispose.family(
  (ref, String userId) => ref.watch(selfStudyRepositoryProvider).plans(userId),
);

typedef ReviewExam = ({Exam exam, String semesterId});

final reviewExamProfileProvider = FutureProvider.autoDispose.family(
  (ref, ({String userId, String semesterId, String examId}) selection) =>
      sl<ExamRepository>().getById(
        userId: selection.userId,
        semesterId: selection.semesterId,
        examId: selection.examId,
      ),
);

final reviewExamsProvider = FutureProvider.autoDispose.family((
  ref,
  String userId,
) async {
  final semesters = await sl<SemesterRepository>().list(userId);
  final repository = sl<ExamRepository>();
  final exams = <ReviewExam>[];
  for (final semester in semesters) {
    exams.addAll([
      for (final exam in await repository.list(
        userId: userId,
        semesterId: semester.id,
      ))
        (exam: exam, semesterId: semester.id),
    ]);
  }
  exams.sort((a, b) => a.exam.startsAt.compareTo(b.exam.startsAt));
  return exams;
});

final reviewBusyProvider = FutureProvider.autoDispose
    .family<BusyCalendar, (String, String)>((ref, key) async {
      final events = await ref.watch(scheduleEventsProvider(key.$1).future);
      return ReviewCalendar(sl()).load(
        key.$1,
        key.$2,
        events.getOrElse((_) => throw StateError('Không tải được lịch học.')),
      );
    });
