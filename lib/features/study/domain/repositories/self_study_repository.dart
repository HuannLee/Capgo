import '../exam_review_plan.dart';
import '../pomodoro.dart';

abstract interface class SelfStudyRepository {
  Future<void> saveSession(String userId, FocusSession session);
  Future<List<FocusSession>> sessions(String userId);
  Future<List<ExamReviewPlan>> plans(String userId);
  Future<void> deletePlan(String userId, String examId);
  Future<void> savePlan(String userId, ExamReviewPlan plan);
}
