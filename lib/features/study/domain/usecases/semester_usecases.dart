import '../entities/semester.dart';
import '../repositories/semester_repository.dart';

class GetSemestersUseCase {
  final SemesterRepository _repository;

  GetSemestersUseCase(this._repository);

  Future<List<Semester>> call(String userId) => _repository.list(userId);
}

class CreateSemesterUseCase {
  static final _academicYearPattern = RegExp(
    r'^([0-9]{4})\s*[-–]\s*([0-9]{4})$',
  );
  final SemesterRepository _repository;

  CreateSemesterUseCase(this._repository);

  static String? validateName(String? value) =>
      (value ?? '').trim().isEmpty ? 'Nhập tên học kỳ.' : null;

  static String? validateAcademicYear(String? value) =>
      _academicYearPattern.hasMatch((value ?? '').trim())
      ? null
      : 'Nhập năm học theo mẫu 2026–2027.';

  Future<void> call({
    required String userId,
    required String name,
    required String academicYear,
  }) async {
    final error = validateName(name) ?? validateAcademicYear(academicYear);
    if (error != null) throw ArgumentError(error);

    final year = _academicYearPattern.firstMatch(academicYear.trim())!;
    await _repository.create(
      userId: userId,
      name: name.trim(),
      academicYear: '${year[1]}–${year[2]}',
    );
  }
}
