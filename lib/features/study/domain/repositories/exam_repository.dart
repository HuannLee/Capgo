import '../entities/exam.dart';

abstract interface class ExamRepository {
  Future<List<Exam>> list({required String userId, required String semesterId});

  Future<ExamProfile?> getById({
    required String userId,
    required String semesterId,
    required String examId,
  });

  Future<void> addChecklistItem({
    required String userId,
    required String semesterId,
    required String examId,
    required String title,
  });

  Future<void> setChecklistItemCompleted({
    required String userId,
    required String semesterId,
    required String examId,
    required int index,
    required bool completed,
  });

  Future<void> create({
    required String userId,
    required String semesterId,
    required String courseId,
    required DateTime startsAt,
    required ExamDetails details,
  });
}
