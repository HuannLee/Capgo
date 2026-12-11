import 'dart:math';

import 'entities/course.dart';

typedef CourseSessionConflict = ({
  String courseName,
  int startMinute,
  int endMinute,
});

class CourseSessionConflicts implements Exception {
  CourseSessionConflicts(this.conflicts);

  final List<CourseSessionConflict> conflicts;
}

void checkCourseSessionConflicts({
  required String courseId,
  required CourseSession session,
  required List<Course> semesterCourses,
}) {
  final conflicts = <CourseSessionConflict>[];
  for (final course in semesterCourses) {
    final other = course.session;
    if (course.id == courseId ||
        other == null ||
        other.weekday != session.weekday) {
      continue;
    }
    final start = max(session.startMinute, other.startMinute);
    final end = min(session.endMinute, other.endMinute);
    if (start < end) {
      conflicts.add((
        courseName: course.name,
        startMinute: start,
        endMinute: end,
      ));
    }
  }
  if (conflicts.isNotEmpty) throw CourseSessionConflicts(conflicts);
}
