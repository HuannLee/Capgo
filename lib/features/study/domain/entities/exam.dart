class Exam {
  const Exam({
    required this.id,
    this.courseId,
    required this.courseName,
    required this.startsAt,
  });

  final String id;
  final String? courseId;
  final String courseName;
  final DateTime startsAt;
}

class ExamDetails {
  const ExamDetails({
    this.type,
    this.room,
    this.seatNumber,
    this.durationMinutes,
    this.weightPercent,
    this.format,
    this.topics,
    this.checklist = const [],
  });

  final String? type;
  final String? room;
  final String? seatNumber;
  final int? durationMinutes;
  final int? weightPercent;
  final String? format;
  final String? topics;
  final List<ExamChecklistItem> checklist;
}

class ExamChecklistItem {
  const ExamChecklistItem({required this.title, this.completed = false});

  static List<ExamChecklistItem> fromLines(String text) => [
    for (final line in text.split('\n'))
      if (line.trim().isNotEmpty) ExamChecklistItem(title: line.trim()),
  ];

  final String title;
  final bool completed;
}

typedef ExamProfile = ({Exam exam, ExamDetails details});
