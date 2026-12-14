import 'study_deadline.dart';
import 'entities/course.dart';

enum CourseResourceKind { syllabus, slide, reference }

class StudyCourseResource {
  const StudyCourseResource({
    this.id,
    this.personal = false,
    required this.kind,
    required this.title,
    this.content,
    this.url,
  });

  final String? id;
  final bool personal;
  final CourseResourceKind kind;
  final String title;
  final String? content;
  final String? url;
}

class StudyCourse {
  const StudyCourse({
    required this.id,
    this.term = "",
    this.session,
    required this.name,
    this.code = "",
    this.credits = 0,
    this.completionPercent,
    this.syllabus,
    this.meetUrl,
    this.resources = const [],
  });

  final String id;
  final String term;
  final CourseSession? session;
  final String name;
  final String code;
  final int credits;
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
    return (100 * submitted / assignments.length).round();
  }
}
