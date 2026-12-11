import 'entities/course.dart';

enum GradeComponent {
  attendance('Chuyên cần', 10),
  project('Bài tập lớn', 20),
  midterm('Giữa kỳ', 20),
  finalExam('Cuối kỳ', 50);

  const GradeComponent(this.label, this.defaultWeight);
  final String label;
  final double defaultWeight;
}

typedef ComponentGrade = ({double? score, double weight});

class CourseGrades {
  CourseGrades(Map<GradeComponent, ComponentGrade> entries)
    : entries = Map.unmodifiable(entries) {
    if (entries.length != GradeComponent.values.length ||
        entries.values.any(
          (grade) =>
              !isInRange(grade.weight, 100) ||
              (grade.score != null && !isInRange(grade.score!, 10)),
        )) {
      throw const FormatException(
        'Điểm từ 0 đến 10 và trọng số từ 0 đến 100%.',
      );
    }
    final total = entries.values.fold(0.0, (sum, grade) => sum + grade.weight);
    if ((total - 100).abs() > 1e-9) {
      throw const FormatException('Tổng trọng số phải bằng 100%.');
    }
  }

  final Map<GradeComponent, ComponentGrade> entries;

  double? get finalScore {
    var total = 0.0;
    for (final grade in entries.values) {
      if (grade.weight == 0) continue;
      final score = grade.score;
      if (score == null) return null;
      total += score * (grade.weight / 100);
    }
    return total.clamp(0.0, 10.0);
  }
}

bool isInRange(double value, double max) =>
    value.isFinite && value >= 0 && value <= max;

typedef GradeResult = ({double? score, double? gpa, String? letter});

GradeResult courseGradeResult(Course course) {
  final saved = (
    score: course.finalScore10,
    gpa: course.gpa4,
    letter: course.letterGrade?.trim(),
  );
  final components = course.grades;
  if (components == null) return saved;
  final score = components.finalScore;
  // Preserve existing conversions only while they still describe this score.
  if (score != null &&
      saved.score != null &&
      (score - saved.score!).abs() < 1e-9) {
    return saved;
  }
  return (score: score, gpa: null, letter: null);
}

typedef GpaSummary = ({double? gpa, int credits, int? earnedCredits});

GpaSummary summarizeGrades(Iterable<Course> courses) {
  var credits = 0;
  var weighted = 0.0;
  var hasGrades = false;
  for (final course in courses) {
    final grade = courseGradeResult(course);
    final gpa = grade.gpa;
    hasGrades |=
        grade.score != null ||
        gpa != null ||
        (grade.letter?.isNotEmpty ?? false);
    if (gpa == null || !isInRange(gpa, 4) || course.credits <= 0) continue;
    credits += course.credits;
    weighted += gpa * course.credits;
  }
  return (
    gpa: credits == 0 ? null : weighted / credits,
    credits: credits,
    // A passing threshold is required before any graded course can count.
    earnedCredits: hasGrades ? null : 0,
  );
}

void validateGpaTarget(double target) {
  if (!isInRange(target, 4)) {
    throw const FormatException('GPA mục tiêu phải nằm trong khoảng 0–4.');
  }
}

double predictRequiredGpa(GpaSummary current, double target, int remaining) {
  validateGpaTarget(target);
  if (remaining <= 0) {
    throw const FormatException('Số tín chỉ còn lại phải là số nguyên dương.');
  }
  final gpa = current.gpa;
  if (gpa == null || current.credits <= 0) {
    throw const FormatException('Chưa đủ dữ liệu GPA tích lũy để dự đoán.');
  }
  final requiredGpa = target + (target - gpa) * current.credits / remaining;
  if (requiredGpa > 4 + 1e-9) {
    throw const FormatException('Mục tiêu vượt khả năng của thang 4.');
  }
  return requiredGpa.clamp(0.0, 4.0);
}
