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
  final bool included;
  CourseGrades(
    Map<GradeComponent, ComponentGrade> entries, {
    this.included = true,
  }) : entries = Map.unmodifiable(entries) {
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

  double requiredFinal(double target) {
    if (!isInRange(target, 10)) {
      throw const FormatException('Nhập mục tiêu từ 0 đến 10.');
    }
    final weight = entries[GradeComponent.finalExam]!.weight;
    if (weight == 0) throw const FormatException('Cuối kỳ có trọng số 0%.');
    var sum = 0.0;
    for (final e in entries.entries) {
      if (e.key == GradeComponent.finalExam || e.value.weight == 0) continue;
      if (e.value.score == null) {
        throw FormatException('Thiếu điểm ${e.key.label}.');
      }
      sum += e.value.score! * e.value.weight;
    }
    final needed = (target * 100 - sum) / weight;
    if (needed > 10 + 1e-9) {
      throw const FormatException('Cần hơn 10 điểm, không thể đạt.');
    }
    return needed < 1e-9 ? 0 : needed.clamp(0.0, 10.0);
  }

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

class GradeScale {
  static const letters = ['A', 'B+', 'B', 'C+', 'C', 'D+', 'D', 'F'];
  final List<double> thresholds, points;
  const GradeScale({
    this.thresholds = const [8.5, 8, 7, 6.5, 5.5, 5, 4, 0],
    this.points = const [4, 3.5, 3, 2.5, 2, 1.5, 1, 0],
  });
  void validate() {
    for (final values in [thresholds, points]) {
      if (values.length != letters.length ||
          values.last != 0 ||
          !isInRange(values.first, identical(values, thresholds) ? 10 : 4) ||
          values.any((v) => !v.isFinite) ||
          List.generate(
            values.length - 1,
            (i) => values[i] - values[i + 1],
          ).any((v) => v <= 1e-9)) {
        throw const FormatException(
          'Ngưỡng và điểm hệ 4 phải giảm dần, F bắt đầu từ 0.',
        );
      }
    }
  }

  GradeResult convert(double? score) {
    if (score == null) return (score: null, gpa: null, letter: null);
    if (!isInRange(score, 10)) {
      throw const FormatException('Điểm ngoài thang 10.');
    }
    final i = thresholds.indexWhere((v) => score + 1e-9 >= v);
    return (score: score, gpa: points[i], letter: letters[i]);
  }
}

// Imported fields stay authoritative. Never mix a new component total into them.
bool hasRecordedGrade(Course c) =>
    c.finalScore10 != null ||
    c.gpa4 != null ||
    (c.letterGrade?.trim().isNotEmpty ?? false);
GradeResult courseGradeResult(Course course) {
  if (!hasRecordedGrade(course)) {
    return course.scale.convert(course.grades?.finalScore);
  }
  final grade = course.scale.convert(course.finalScore10);
  final letter = course.letterGrade?.trim();
  final index = GradeScale.letters.indexOf(letter ?? '');
  return (
    score: course.finalScore10,
    gpa: course.gpa4 ?? (index < 0 ? grade.gpa : course.scale.points[index]),
    letter: letter == null || letter.isEmpty ? grade.letter : letter,
  );
}

String creditDetails(Iterable<Course> courses) {
  final summary = summarizeGrades(courses);
  final total = courses.fold(0, (n, c) => n + c.credits);
  final missing = courses.where((c) => courseGradeResult(c).gpa == null).length;
  return '$total TC đăng ký · ${summary.credits} TC tính GPA · ${summary.earnedCredits} TC đạt · $missing môn thiếu điểm';
}

typedef GpaSummary = ({double? gpa, int credits, int? earnedCredits});

GpaSummary summarizeGrades(Iterable<Course> courses) {
  var credits = 0;
  var weighted = 0.0;
  var earned = 0;
  for (final course in courses) {
    final grade = courseGradeResult(course);
    final gpa = grade.gpa;
    if (gpa == null || !isInRange(gpa, 4) || course.credits <= 0) continue;
    if (gpa > 0 && grade.letter != 'F') earned += course.credits;
    if (course.grades?.included == false) continue;
    credits += course.credits;
    weighted += gpa * course.credits;
  }
  return (
    gpa: credits == 0 ? null : weighted / credits,
    credits: credits,
    earnedCredits: earned,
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
