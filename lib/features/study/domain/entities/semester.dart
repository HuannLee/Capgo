class Semester {
  final bool isCurrent;
  final String id;
  final String name;
  final String academicYear;

  const Semester({
    this.isCurrent = false,
    required this.id,
    required this.name,
    required this.academicYear,
  });
}
