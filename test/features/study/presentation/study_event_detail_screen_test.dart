import 'package:capgo/features/study/domain/schedule_event.dart';
import 'package:capgo/features/study/presentation/screens/study_event_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('hiển thị sự kiện có giờ kết thúc sang ngày hôm sau', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudyEventDetailScreen(
          event: ScheduleEvent(
            id: 'e1',
            title: 'Học nhóm',
            start: DateTime(2026, 12, 11, 23),
            end: DateTime(2026, 12, 12, 1, 30),
          ),
        ),
      ),
    );

    expect(find.text('Chi tiết sự kiện'), findsOneWidget);
    expect(find.text('Học nhóm'), findsOneWidget);
    expect(find.text('11/12/2026'), findsOneWidget);
    expect(find.text('23:00'), findsOneWidget);
    expect(find.text('12/12/2026 01:30'), findsOneWidget);
  });

  testWidgets('hiển thị bản ghi cũ thiếu giờ kết thúc', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudyEventDetailScreen(
          event: ScheduleEvent(
            id: 'e2',
            title: 'Ôn thi',
            start: DateTime(2026, 12, 11, 8),
            end: null,
          ),
        ),
      ),
    );

    expect(find.text('Giờ kết thúc'), findsOneWidget);
    expect(find.text('Chưa có'), findsOneWidget);
  });
}
