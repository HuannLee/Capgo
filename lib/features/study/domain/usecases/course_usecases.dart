import '../entities/course.dart';
import '../repositories/course_repository.dart';

class GetCoursesUseCase {
  GetCoursesUseCase(this._repository);

  final CourseRepository _repository;

  Future<List<Course>> call({
    required String userId,
    required String semesterId,
  }) => _repository.list(userId: userId, semesterId: semesterId);
}

class CreateCourseUseCase {
  CreateCourseUseCase(this._repository);

  static final _digits = RegExp(r'^[0-9]+$');
  final CourseRepository _repository;

  static String? validateCode(String? value) =>
      (value ?? '').trim().isEmpty ? 'Nhập mã môn.' : null;

  static String? validateName(String? value) =>
      (value ?? '').trim().isEmpty ? 'Nhập tên môn.' : null;

  static String? validateCredits(String? value) {
    final input = (value ?? '').trim();
    return _digits.hasMatch(input) && (int.tryParse(input) ?? 0) > 0
        ? null
        : 'Nhập số tín chỉ là số nguyên dương.';
  }

  Future<void> call({
    required String userId,
    required String semesterId,
    required String code,
    required String name,
    required String credits,
  }) async {
    final error =
        validateCode(code) ?? validateName(name) ?? validateCredits(credits);
    if (error != null) throw ArgumentError(error);

    await _repository.create(
      userId: userId,
      semesterId: semesterId,
      code: code.trim().toUpperCase(),
      name: name.trim(),
      credits: int.parse(credits.trim()),
    );
  }
}

class SaveCourseSessionUseCase {
  SaveCourseSessionUseCase(this._repository);

  final CourseRepository _repository;

  static String? validateClassCode(String? value) =>
      (value ?? '').trim().isEmpty ? 'Nhập mã lớp.' : null;

  static String? validateTimeRange(int startMinute, int endMinute) =>
      endMinute > startMinute ? null : 'Giờ kết thúc phải sau giờ bắt đầu.';

  Future<void> call({
    required String userId,
    required String semesterId,
    required String courseId,
    required CourseSession session,
  }) async {
    final error =
        validateClassCode(session.classCode) ??
        validateTimeRange(session.startMinute, session.endMinute);
    if (error != null) throw ArgumentError(error);
    if (session.weekday < DateTime.monday ||
        session.weekday > DateTime.sunday ||
        session.startMinute < 0 ||
        session.endMinute >= Duration.minutesPerDay) {
      throw ArgumentError('Thứ hoặc giờ học không hợp lệ.');
    }

    final room = session.room?.trim();
    await _repository.saveSession(
      userId: userId,
      semesterId: semesterId,
      courseId: courseId,
      session: CourseSession(
        classCode: session.classCode.trim(),
        weekday: session.weekday,
        startMinute: session.startMinute,
        endMinute: session.endMinute,
        room: room == null || room.isEmpty ? null : room,
      ),
    );
  }
}
