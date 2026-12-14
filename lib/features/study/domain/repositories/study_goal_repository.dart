import '../exam_review_plan.dart';
import '../pomodoro.dart';
import '../study_deadline.dart';

class StudyTask {
  const StudyTask(
    this.id,
    this.title,
    this.due, {
    this.courseId,
    this.course,
    this.minutes,
    this.done = false,
    this.status = 'Chưa làm',
    this.exam,
  });
  final String id, title, status;
  final DateTime due;
  final String? courseId, course, exam;
  final int? minutes;
  final bool done;
  bool get personal => id.startsWith('g:');
  String get source => id.substring(2);
}

class StudyBoard {
  const StudyBoard({this.goals = const [], this.pins = const {}, this.target});
  final List<StudyTask> goals;
  final Set<String> pins;
  final int? target;
  List<StudyTask> priorities(
    DateTime now,
    Iterable<StudyDeadline> deadlines,
    Iterable<ExamReviewPlan> plans, {
    bool all = false,
  }) {
    final entries = <String, ({StudyTask task, int rank})>{};
    void add(StudyTask task, int rank) {
      final priority = task.done
          ? 8
          : pins.contains(task.id)
          ? 0
          : rank;
      if (priority <= 5 || all) entries[task.id] = (task: task, rank: priority);
    }

    for (final d in deadlines) {
      if (d.status == DeadlineStatus.submitted) continue;
      final left = d.dueAt.difference(now);
      add(
        StudyTask(
          'd:${d.id}',
          d.title,
          d.dueAt,
          courseId: d.courseId,
          course: d.courseName,
          status: left.isNegative
              ? 'Quá hạn'
              : d.status == DeadlineStatus.inProgress
              ? 'Đang làm'
              : 'Chưa làm',
        ),
        left.isNegative
            ? 1
            : left <= const Duration(days: 1)
            ? 2
            : left <= const Duration(days: 3)
            ? 5
            : 6,
      );
    }
    for (final p in plans) {
      if (!p.exam.startsAt.isAfter(now)) continue;
      for (final day in p.days) {
        for (final topic in day.topics) {
          if (p.completed.contains(topic)) continue;
          final slot = p.slots.where((s) => s.topic == topic).firstOrNull;
          final time = slot?.start ?? day.day;
          add(
            StudyTask(
              'r:${p.exam.id}:$topic',
              topic,
              time,
              course: p.exam.courseName,
              courseId: p.exam.courseId,
              exam: p.exam.id,
              minutes: p.minutes(topic),
              status:
                  slot != null &&
                      slot.start
                          .add(Duration(minutes: slot.minutes))
                          .isBefore(now)
                  ? 'Đã lỡ'
                  : 'Chưa ôn',
            ),
            studyDay(time) == studyDay(now) ? 3 : 6,
          );
        }
      }
    }
    for (final g in goals) {
      add(g, studyDay(g.due) == studyDay(now) ? 4 : 6);
    }
    final sorted = entries.values.toList()
      ..sort((a, b) {
        final rank = a.rank.compareTo(b.rank);
        if (rank != 0) return rank;
        final time = a.task.due.compareTo(b.task.due);
        return time != 0 ? time : a.task.id.compareTo(b.task.id);
      });
    return sorted.map((e) => e.task).toList();
  }
}

abstract interface class StudyGoalRepository {
  Future<StudyBoard> goals(String userId);
  Future<void> addGoal(
    String userId,
    String title, {
    String? id,
    DateTime? due,
  });
  Future<void> complete(String user, String id, bool value);
  Future<void> remove(String user, String id);
  Future<void> pin(String user, String key, bool value);
  Future<void> target(String user, int minutes);
}
