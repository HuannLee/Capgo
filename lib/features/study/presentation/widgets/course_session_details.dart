import 'package:flutter/material.dart';

import '../../domain/entities/course.dart';

const courseWeekdays = {
  DateTime.monday: 'Thứ hai',
  DateTime.tuesday: 'Thứ ba',
  DateTime.wednesday: 'Thứ tư',
  DateTime.thursday: 'Thứ năm',
  DateTime.friday: 'Thứ sáu',
  DateTime.saturday: 'Thứ bảy',
  DateTime.sunday: 'Chủ nhật',
};

TimeOfDay courseTimeOfDay(int minutes) => TimeOfDay(
  hour: minutes ~/ Duration.minutesPerHour,
  minute: minutes % Duration.minutesPerHour,
);

String formatCourseTime(BuildContext context, int minutes) =>
    MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(courseTimeOfDay(minutes), alwaysUse24HourFormat: true);

class CourseSessionDetails extends StatelessWidget {
  const CourseSessionDetails({
    super.key,
    required this.session,
    this.showWeekday = false,
  });

  final CourseSession session;
  final bool showWeekday;

  @override
  Widget build(BuildContext context) {
    final weekday = showWeekday ? '${courseWeekdays[session.weekday]} · ' : '';
    final start = formatCourseTime(context, session.startMinute);
    final end = formatCourseTime(context, session.endMinute);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Lớp ${session.classCode}'),
        Text('$weekday$start–$end'),
        if (session.room case final room?) Text('Phòng $room'),
      ],
    );
  }
}
