import '../entities/semester.dart';

abstract interface class SemesterRepository {
  Future<List<Semester>> list(String userId);

  Future<void> setCurrent(String userId, String id);
  Future<void> create({
    required String userId,
    required String name,
    required String academicYear,
  });
}
