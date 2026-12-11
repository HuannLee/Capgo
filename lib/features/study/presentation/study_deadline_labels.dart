import 'package:intl/intl.dart';

import '../domain/study_deadline.dart';

extension DeadlinePresentation on StudyDeadline {
  String get formattedDue =>
      DateFormat('dd/MM/yyyy HH:mm').format(dueAt.toLocal());
}

extension DeadlineStatusPresentation on DeadlineStatus {
  String get label => switch (this) {
    DeadlineStatus.todo => 'Chưa làm',
    DeadlineStatus.inProgress => 'Đang làm',
    DeadlineStatus.submitted => 'Đã nộp',
    DeadlineStatus.overdue => 'Quá hạn',
  };
}
