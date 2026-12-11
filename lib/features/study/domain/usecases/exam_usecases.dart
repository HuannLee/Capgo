import '../entities/exam.dart';
import '../repositories/exam_repository.dart';

class GetExamsUseCase {
  GetExamsUseCase(this._repository);

  final ExamRepository _repository;

  Future<List<Exam>> call({
    required String userId,
    required String semesterId,
  }) => _repository.list(userId: userId, semesterId: semesterId);
}

class GetExamDetailsUseCase {
  GetExamDetailsUseCase(this._repository);

  final ExamRepository _repository;

  Future<ExamProfile?> call({
    required String userId,
    required String semesterId,
    required String examId,
  }) => _repository.getById(
    userId: userId,
    semesterId: semesterId,
    examId: examId,
  );
}

class ManageExamChecklistUseCase {
  ManageExamChecklistUseCase(this._repository);

  final ExamRepository _repository;

  static String? validateTitle(String? value) =>
      (value ?? '').trim().isEmpty ? 'Nhập tên việc.' : null;

  Future<void> add({
    required String userId,
    required String semesterId,
    required String examId,
    required String title,
  }) async {
    final error = validateTitle(title);
    if (error != null) throw ArgumentError(error);
    await _repository.addChecklistItem(
      userId: userId,
      semesterId: semesterId,
      examId: examId,
      title: title.trim(),
    );
  }

  Future<void> setCompleted({
    required String userId,
    required String semesterId,
    required String examId,
    required int index,
    required bool completed,
  }) => _repository.setChecklistItemCompleted(
    userId: userId,
    semesterId: semesterId,
    examId: examId,
    index: index,
    completed: completed,
  );
}

class CreateExamUseCase {
  CreateExamUseCase(this._repository);

  final ExamRepository _repository;

  static String? validateCourse(String? value) =>
      (value ?? '').trim().isEmpty ? 'Chọn môn thi.' : null;

  static String? validateDate(DateTime? value) =>
      value == null ? 'Chọn ngày thi.' : null;

  static String? validateTime(int? value) =>
      value == null || value < 0 || value >= Duration.minutesPerDay
      ? 'Chọn giờ thi.'
      : null;

  Future<void> call({
    required String userId,
    required String semesterId,
    required String? courseId,
    required DateTime? date,
    required int? minuteOfDay,
    required ExamDetails details,
  }) async {
    final error =
        validateCourse(courseId) ??
        validateDate(date) ??
        validateTime(minuteOfDay);
    if (error != null) throw ArgumentError(error);
    final duration = details.durationMinutes;
    final weight = details.weightPercent;
    if (duration != null && duration <= 0) {
      throw ArgumentError('Thời lượng phải lớn hơn 0.');
    }
    if (weight != null && (weight < 0 || weight > 100)) {
      throw ArgumentError('Tỷ trọng điểm phải từ 0 đến 100.');
    }

    await _repository.create(
      userId: userId,
      semesterId: semesterId,
      courseId: courseId!,
      startsAt: DateTime(
        date!.year,
        date.month,
        date.day,
        minuteOfDay! ~/ Duration.minutesPerHour,
        minuteOfDay % Duration.minutesPerHour,
      ),
      details: details,
    );
  }
}
