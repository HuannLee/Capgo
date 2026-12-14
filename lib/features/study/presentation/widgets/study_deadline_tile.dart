import 'package:intl/intl.dart';
import 'assignment_ui.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/paper_card.dart';
import '../../domain/study_deadline.dart';
import '../study_deadline_labels.dart';
import '../screens/study_deadline_detail_screen.dart';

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
  Widget build(BuildContext context) {
    final due = deadline.dueAt.toLocal();
    final today = DateUtils.isSameDay(due, now);
    final urgent =
        deadline.status != DeadlineStatus.submitted &&
        (today || due.isBefore(now));
    final tone = urgent ? context.urgent : context.muted;
    final color = deadline.status == DeadlineStatus.submitted
        ? context.sage
        : context.coffee;
    return PaperCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => StudyDeadlineDetailScreen(
            userId: userId,
            deadlineId: deadline.id,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  deadline.personal
                      ? Icons.edit_outlined
                      : Icons.assignment_outlined,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(deadline.title, style: strong),
                    Text(
                      deadline.courseName,
                      style: TextStyle(fontSize: 12, color: context.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              Tooltip(
                message: 'Hạn nộp ${deadline.formattedDue}',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.schedule, size: 15, color: tone),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        DateFormat(
                          today
                              ? "HH:mm 'hôm nay'"
                              : due.year == now.year
                              ? 'dd/MM · HH:mm'
                              : 'dd/MM/yyyy · HH:mm',
                        ).format(due),
                        style: TextStyle(
                          color: tone,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              DeadlineBadge(deadline, now),
            ],
          ),
        ],
      ),
    );
  }
}
