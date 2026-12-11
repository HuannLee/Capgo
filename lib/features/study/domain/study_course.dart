import 'study_deadline.dart';

enum CourseResourceKind { slide, reference }

class StudyCourseResource {
  const StudyCourseResource({
    required this.kind,
    required this.title,
    this.content,
    this.url,
  });

  final CourseResourceKind kind;
  final String title;
  final String? content;
  final String? url;
}

class StudyCourse {
  const StudyCourse({
    required this.id,
    required this.name,
    this.completionPercent,
    this.syllabus,
    this.meetUrl,
    this.resources = const [],
  });

  final String id;
  final String name;
  final int? completionPercent;
  final String? syllabus;
  final String? meetUrl;
  final List<StudyCourseResource> resources;

  List<StudyDeadline> assignments(Iterable<StudyDeadline> deadlines) =>
      deadlines.where((deadline) => deadline.courseId == id).toList()
        ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

  int? progressFor(List<StudyDeadline> assignments) {
    if (assignments.isEmpty) return null;
    final submitted = assignments
        .where((d) => d.status == DeadlineStatus.submitted)
        .length;
    return completionPercent?.clamp(0, 100) ??
        (100 * submitted / assignments.length).round();
  }
}
