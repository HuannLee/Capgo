import '../grades.dart' show CourseGrades;

class Course {
  const Course({
    required this.id,
    required this.code,
    required this.name,
    required this.credits,
    this.session,
    this.finalScore10,
    this.gpa4,
    this.letterGrade,
    this.grades,
  });

  final String id;
  final String code;
  final String name;
  final int credits;
  final CourseSession? session;
  final double? finalScore10;
  final double? gpa4;
  final String? letterGrade;
  final CourseGrades? grades;
}

class CourseSession {
  const CourseSession({
    required this.classCode,
    required this.weekday,
    required this.startMinute,
    required this.endMinute,
    this.room,
  });

  final String classCode;
  // ISO weekday: Monday = 1, Sunday = 7.
  final int weekday;
  final int startMinute;
  final int endMinute;
  final String? room;
}
