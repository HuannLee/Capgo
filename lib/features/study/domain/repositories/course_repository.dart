import '../entities/course.dart';

class DuplicateCourseCode implements Exception {
  const DuplicateCourseCode();
}

abstract interface class CourseRepository {
  Future<List<Course>> list({
    required String userId,
    required String semesterId,
  });

  Future<void> create({
    required String userId,
    required String semesterId,
    required String code,
    required String name,
    required int credits,
  });

  Future<void> saveSession({
    required String userId,
    required String semesterId,
    required String courseId,
    required CourseSession session,
  });
}
