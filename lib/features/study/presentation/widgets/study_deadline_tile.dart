import 'package:flutter/material.dart';

import '../../../../core/widgets/paper_card.dart';
import '../../domain/study_deadline.dart';
import '../screens/study_deadline_detail_screen.dart';
import '../study_deadline_labels.dart';

class StudyDeadlineTile extends StatelessWidget {
  const StudyDeadlineTile({
    super.key,
    required this.userId,
    required this.deadline,
    required this.now,
  });

  final String userId;
  final StudyDeadline deadline;
  final DateTime now;

  @override
  Widget build(BuildContext context) => PaperCard(
    onTap: () => Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            StudyDeadlineDetailScreen(userId: userId, deadlineId: deadline.id),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(deadline.title, style: Theme.of(context).textTheme.titleMedium),
        Text(deadline.courseName),
        Text('Hạn nộp ${deadline.formattedDue}'),
        Text(deadline.statusAt(now).label),
      ],
    ),
  );
}
