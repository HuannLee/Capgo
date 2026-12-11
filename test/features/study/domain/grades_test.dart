import 'package:capgo/features/study/domain/entities/course.dart';
import 'package:capgo/features/study/domain/grades.dart';
import 'package:flutter_test/flutter_test.dart';

CourseGrades grades({
  double attendanceWeight = 10,
  double? attendance = 0,
  double? exam = 10,
}) => CourseGrades({
  GradeComponent.attendance: (score: attendance, weight: attendanceWeight),
  GradeComponent.project: (score: 10, weight: 20),
  GradeComponent.midterm: (score: 10, weight: 20),
  GradeComponent.finalExam: (score: exam, weight: 50),
});

void main() {
  test('trọng số phải hợp lệ và cộng đúng 100%', () {
    expect(() => grades(attendanceWeight: 9.99), throwsFormatException);
    expect(() => grades(attendanceWeight: -1), throwsFormatException);
    expect(() => grades(attendanceWeight: double.nan), throwsFormatException);
    expect(
      CourseGrades({
        GradeComponent.attendance: (score: 0, weight: 10.25),
        GradeComponent.project: (score: 0, weight: 20.5),
        GradeComponent.midterm: (score: null, weight: 0),
        GradeComponent.finalExam: (score: 0, weight: 69.25),
      }).finalScore,
      0,
    );
  });

  test('điểm 0 được tính, ô trống có trọng số dương chặn tổng kết', () {
    expect(grades().finalScore, 9);
    expect(grades(attendance: null).finalScore, isNull);
    expect(grades(exam: null).finalScore, isNull);
    expect(() => grades(attendance: -0.1), throwsFormatException);
    expect(() => grades(exam: 10.1), throwsFormatException);
  });

  test('giữ quy đổi đã lưu khi tổng kết khớp và chờ quy đổi khi thay đổi', () {
    Course course(CourseGrades? components) => Course(
      id: 'a',
      name: 'Môn A',
      code: 'A',
      credits: 3,
      finalScore10: 9,
      gpa4: 4,
      letterGrade: 'A',
      grades: components,
    );
    const saved = (score: 9.0, gpa: 4.0, letter: 'A');
    expect(courseGradeResult(course(null)), saved);
    expect(courseGradeResult(course(grades())), saved);
    expect(courseGradeResult(course(grades(attendance: 10))), (
      score: 10.0,
      gpa: null,
      letter: null,
    ));
    expect(courseGradeResult(course(grades(exam: null))).score, isNull);
  });

  test('GPA hệ 4 theo tín chỉ, tín chỉ đạt chờ ngưỡng chính thức', () {
    const courses = [
      Course(id: 'a', name: 'A', code: 'A', credits: 3, gpa4: 4),
      Course(id: 'b', name: 'B', code: 'B', credits: 1, gpa4: 0),
      Course(id: 'c', name: 'C', code: 'C', credits: 5, finalScore10: 8),
      Course(id: 'd', name: 'D', code: 'D', credits: 7),
    ];
    expect(summarizeGrades(courses), (
      gpa: 3.0,
      credits: 4,
      earnedCredits: null,
    ));
    expect(summarizeGrades([courses.last]), (
      gpa: null,
      credits: 0,
      earnedCredits: 0,
    ));
  });

  test('dự đoán có trọng số và kiểm tra điều kiện thang 4', () {
    const current = (gpa: 3.0, credits: 60, earnedCredits: null);
    expect(predictRequiredGpa(current, 3.2, 30), closeTo(3.6, 1e-9));
    expect(predictRequiredGpa(current, 1, 30), 0);
    expect(() => predictRequiredGpa(current, 3.5, 10), throwsFormatException);
    expect(() => predictRequiredGpa(current, 3.2, 0), throwsFormatException);
    expect(() => predictRequiredGpa(current, 4.1, 30), throwsFormatException);
    expect(
      () => predictRequiredGpa(summarizeGrades([]), 3.2, 30),
      throwsFormatException,
    );
  });
}
