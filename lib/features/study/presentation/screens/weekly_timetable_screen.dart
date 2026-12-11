import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/semester.dart';
import '../widgets/course_session_details.dart';

class WeeklyTimetableScreen extends ConsumerWidget {
  const WeeklyTimetableScreen({
    super.key,
    required this.userId,
    required this.semester,
    required this.courses,
  });

  final String userId;
  final Semester semester;
  final List<Course> courses;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Thời khóa biểu')),
      body: currentUserId == userId
          ? _buildTimetable(context)
          : const Center(child: Text('Đăng nhập để xem thời khóa biểu.')),
    );
  }

  Widget _buildTimetable(BuildContext context) {
    final days = <int, List<({String name, CourseSession session})>>{};
    for (final course in courses) {
      if (course.session case final session?) {
        (days[session.weekday] ??= []).add((
          name: course.name,
          session: session,
        ));
      }
    }
    for (final sessions in days.values) {
      sessions.sort(
        (a, b) => a.session.startMinute.compareTo(b.session.startMinute),
      );
    }

    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(semester.name, style: textTheme.titleLarge),
        Text(semester.academicYear),
        const SizedBox(height: 16),
        if (days.isEmpty)
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  'Chưa có buổi học nào được xếp',
                  style: textTheme.titleMedium,
                ),
                const Text(
                  'Quay lại Kế hoạch học kỳ và chọn Xếp lớp ở môn cần lên lịch.',
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 12.0;
              final minDayWidth =
                  MediaQuery.textScalerOf(context).scale(16) * 14;
              final columns =
                  ((constraints.maxWidth + spacing) / (minDayWidth + spacing))
                      .floor()
                      .clamp(1, courseWeekdays.length);
              final width =
                  (constraints.maxWidth - (columns - 1) * spacing) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final day in courseWeekdays.entries)
                    SizedBox(
                      width: width,
                      child: _TimetableDay(
                        day: day.value,
                        entries: days[day.key] ?? const [],
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _TimetableDay extends StatelessWidget {
  const _TimetableDay({required this.day, required this.entries});

  final String day;
  final List<({String name, CourseSession session})> entries;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return PaperCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            day,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (entries.isEmpty) const Text('Không có buổi học'),
          for (final entry in entries) ...[
            const Divider(height: 1),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  '${formatCourseTime(context, entry.session.startMinute)}–'
                  '${formatCourseTime(context, entry.session.endMinute)}',
                  style: textTheme.titleSmall,
                ),
                Text(entry.name, style: textTheme.titleMedium),
                Text('Lớp ${entry.session.classCode}'),
                if (entry.session.room case final room?) Text('Phòng $room'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
