abstract interface class StudyGoalRepository {
  Future<List<String>> goals(String userId);
  Future<void> addGoal(String userId, String title);
}
