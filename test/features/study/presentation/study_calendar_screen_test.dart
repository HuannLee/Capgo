import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:capgo/features/study/domain/schedule_event.dart';
import 'package:capgo/features/study/domain/schedule_reminders.dart';
import 'package:capgo/features/study/presentation/providers/study_schedule_providers.dart';
import 'package:capgo/features/study/presentation/screens/study_calendar_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';

class _Repository extends Mock implements ScheduleRepository {}

class _Notifications extends Mock implements ScheduleReminderNotifications {}

final _titleField = find.byKey(const ValueKey('schedule-event-title'));
final _notesField = find.byKey(const ValueKey('schedule-event-notes'));

class _AuthController extends AuthController {
  @override
  AuthState build() => const AuthState(
    user: UserProfile(
      id: 'u1',
      fullName: 'An',
      username: 'an',
      email: 'an@example.com',
      studentId: '',
      className: '',
      university: '',
    ),
  );
}

void main() {
  testWidgets('sửa sự kiện từ danh sách và hiển thị dữ liệu đã cập nhật', (
    tester,
  ) async {
    final repository = _Repository();
    final today = DateUtils.dateOnly(DateTime.now());
    final start = DateTime(today.year, today.month, today.day, 9);
    final end = DateTime(today.year, today.month, today.day, 10);
    var event = ScheduleEvent(
      id: 'e1',
      title: 'Học nhóm',
      start: start,
      end: end,
    );
    when(() => repository.list('u1')).thenAnswer((_) async => right([event]));
    when(
      () => repository.update(
        userId: 'u1',
        eventId: 'e1',
        title: 'Ôn thi',
        start: start,
        end: end,
      ),
    ).thenAnswer((_) async {
      event = ScheduleEvent(id: 'e1', title: 'Ôn thi', start: start, end: end);
      return right(event);
    });

    await _openCalendar(tester, repository);
    await tester.tap(find.text('Học nhóm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sửa'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(_titleField).controller?.text, 'Học nhóm');
    final format = DateFormat('dd/MM/yyyy HH:mm');
    final formScroll = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text(format.format(end)),
      200,
      scrollable: formScroll,
    );
    expect(find.text(format.format(start)), findsOneWidget);
    expect(find.text(format.format(end)), findsOneWidget);
    await tester.scrollUntilVisible(_titleField, -200, scrollable: formScroll);
    await tester.enterText(_titleField, '   ');
    await tester.tap(find.text('Lưu sự kiện'));
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng nhập tiêu đề.'), findsOneWidget);

    await tester.enterText(_titleField, ' Ôn thi ');
    await tester.tap(find.text('Lưu sự kiện'));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết sự kiện'), findsOneWidget);
    expect(find.text('Ôn thi'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Ôn thi'), findsOneWidget);
    expect(find.text('Học nhóm'), findsNothing);
    verify(
      () => repository.update(
        userId: 'u1',
        eventId: 'e1',
        title: 'Ôn thi',
        start: start,
        end: end,
      ),
    ).called(1);
  });

  testWidgets('hủy giữ sự kiện, xác nhận xóa và tải lại danh sách', (
    tester,
  ) async {
    final repository = _Repository();
    final today = DateUtils.dateOnly(DateTime.now());
    final events = [
      ScheduleEvent(
        id: 'e1',
        title: 'Học nhóm',
        start: DateTime(today.year, today.month, today.day, 9),
        end: null,
      ),
      ScheduleEvent(
        id: 'e2',
        title: 'Ôn thi',
        start: DateTime(today.year, today.month, today.day, 10),
        end: null,
      ),
    ];
    when(
      () => repository.list('u1'),
    ).thenAnswer((_) async => right(List.of(events)));
    var failDelete = true;
    when(() => repository.delete(userId: 'u1', eventId: 'e1')).thenAnswer((
      _,
    ) async {
      if (failDelete) return left(const CacheFailure('Không thể xóa sự kiện.'));
      events.removeAt(0);
      return right(unit);
    });

    await _openCalendar(tester, repository);
    await tester.tap(find.text('Học nhóm'));
    await tester.pumpAndSettle();

    Future<void> openDialog() async {
      await tester.tap(find.text('Xóa'));
      await tester.pumpAndSettle();
      expect(find.text('Xóa sự kiện?'), findsOneWidget);
    }

    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Xóa'),
    );
    await openDialog();
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(find.text('Học nhóm'), findsOneWidget);
    verifyNever(() => repository.delete(userId: 'u1', eventId: 'e1'));

    await openDialog();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('Không thể xóa sự kiện.'), findsOneWidget);
    expect(find.text('Chi tiết sự kiện'), findsOneWidget);
    expect(find.text('Học nhóm'), findsOneWidget);

    failDelete = false;
    await openDialog();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('Lịch học & Thời khóa biểu'), findsOneWidget);
    expect(find.text('Học nhóm'), findsNothing);
    expect(find.text('Ôn thi'), findsOneWidget);
    verify(() => repository.delete(userId: 'u1', eventId: 'e1')).called(2);
  });

  testWidgets('mặc định hôm nay và lọc sự kiện qua đêm khi đổi ngày', (
    tester,
  ) async {
    final repository = _Repository();
    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = DateUtils.addDaysToDate(today, -1);
    final tomorrow = DateUtils.addDaysToDate(today, 1);
    final lateYesterday = DateTime(
      yesterday.year,
      yesterday.month,
      yesterday.day,
      23,
    );
    final morning = DateTime(today.year, today.month, today.day, 1);
    final events = [
      ScheduleEvent(
        id: 'night',
        title: 'Qua đêm',
        start: lateYesterday,
        end: morning,
      ),
      ScheduleEvent(
        id: 'midnight',
        title: 'Kết thúc lúc nửa đêm',
        start: lateYesterday,
        end: today,
      ),
      ScheduleEvent(id: 'legacy', title: 'Lịch cũ', start: morning, end: null),
      ScheduleEvent(
        id: 'tomorrow',
        title: 'Lịch ngày mai',
        start: tomorrow,
        end: null,
      ),
    ];
    when(() => repository.list('u1')).thenAnswer((_) async => right(events));

    await _openCalendar(tester, repository);
    final format = DateFormat('dd/MM/yyyy');
    expect(find.text(format.format(today)), findsOneWidget);
    expect(find.text('Qua đêm'), findsOneWidget);
    expect(find.text('Lịch cũ'), findsOneWidget);
    expect(find.text('Kết thúc lúc nửa đêm'), findsNothing);
    expect(find.text('Lịch ngày mai'), findsNothing);

    await tester.tap(find.text('Ngày trước'));
    await tester.pumpAndSettle();
    expect(find.text(format.format(yesterday)), findsOneWidget);
    expect(find.text('Qua đêm'), findsOneWidget);
    expect(find.text('Kết thúc lúc nửa đêm'), findsOneWidget);
    expect(find.text('Lịch cũ'), findsNothing);

    await tester.tap(find.text('Ngày sau'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ngày sau'));
    await tester.pumpAndSettle();
    expect(find.text(format.format(tomorrow)), findsOneWidget);
    expect(find.text('Lịch ngày mai'), findsOneWidget);
    expect(find.text('Qua đêm'), findsNothing);

    await tester.tap(find.text('Thêm sự kiện'));
    await tester.pumpAndSettle();
    await tester.enterText(_titleField, 'Lịch ngày mai');
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    final startTile = find.ancestor(
      of: find.text('Bắt đầu'),
      matching: find.byType(ListTile),
    );
    expect(
      tester.widget<ListTile>(startTile).subtitle,
      isA<Text>().having(
        (text) => text.data,
        'ngày bắt đầu',
        startsWith(format.format(tomorrow)),
      ),
    );
  });

  testWidgets('đổi tuần và hiển thị sự kiện qua ranh giới Chủ nhật–thứ Hai', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _Repository();
    final today = DateUtils.dateOnly(DateTime.now());
    final monday = DateUtils.addDaysToDate(
      today,
      DateTime.monday - today.weekday,
    );
    final sunday = DateUtils.addDaysToDate(monday, 6);
    final nextMonday = DateUtils.addDaysToDate(monday, 7);
    final nextSunday = DateUtils.addDaysToDate(monday, 13);
    final sundayNight = DateTime(sunday.year, sunday.month, sunday.day, 23);
    final mondayMorning = DateTime(
      nextMonday.year,
      nextMonday.month,
      nextMonday.day,
      1,
    );
    final events = [
      ScheduleEvent(
        id: 'night',
        title: 'Học xuyên đêm',
        start: sundayNight,
        end: mondayMorning,
      ),
      ScheduleEvent(
        id: 'midnight',
        title: 'Kết thúc lúc 00:00',
        start: sundayNight,
        end: nextMonday,
      ),
      ScheduleEvent(
        id: 'monday',
        title: 'Lịch thứ Hai',
        start: nextMonday,
        end: null,
      ),
    ];
    when(() => repository.list('u1')).thenAnswer((_) async => right(events));
    await _openCalendar(tester, repository);

    final format = DateFormat('dd/MM/yyyy');
    Finder heading(String weekday, DateTime day) =>
        find.text('$weekday, ${format.format(day)}');
    final overnight = find.text('Học xuyên đêm');
    await tester.tap(find.text('Tuần'));
    await tester.pumpAndSettle();
    expect(
      find.text('${format.format(monday)} – ${format.format(sunday)}'),
      findsOneWidget,
    );
    expect(heading('Thứ Hai', monday), findsOneWidget);
    expect(
      tester.getTopLeft(heading('Chủ nhật', sunday)).dy,
      lessThan(tester.getTopLeft(overnight).dy),
    );
    expect(find.text('Kết thúc lúc 00:00'), findsOneWidget);
    expect(find.text('Lịch thứ Hai'), findsNothing);

    await tester.tap(find.text('Tuần sau'));
    await tester.pumpAndSettle();
    expect(
      find.text('${format.format(nextMonday)} – ${format.format(nextSunday)}'),
      findsOneWidget,
    );
    final overnightY = tester.getTopLeft(overnight).dy;
    expect(
      overnightY,
      greaterThan(tester.getTopLeft(heading('Thứ Hai', nextMonday)).dy),
    );
    expect(
      overnightY,
      lessThan(
        tester
            .getTopLeft(
              heading('Thứ Ba', DateUtils.addDaysToDate(nextMonday, 1)),
            )
            .dy,
      ),
    );
    expect(find.text('Kết thúc lúc 00:00'), findsNothing);
    expect(find.text('Lịch thứ Hai'), findsOneWidget);

    await tester.tap(overnight);
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết sự kiện'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tuần trước'));
    await tester.pumpAndSettle();
    expect(
      find.text('${format.format(monday)} – ${format.format(sunday)}'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ngày'));
    await tester.pumpAndSettle();
    expect(find.text(format.format(today)), findsOneWidget);
    expect(find.text('Ngày trước'), findsOneWidget);
  });
  testWidgets('đổi tháng qua năm mới và chọn ngày có sự kiện qua đêm', (
    tester,
  ) async {
    final repository = _Repository();
    final today = DateUtils.dateOnly(DateTime.now());
    final decemberYear = today.month <= 6 ? today.year - 1 : today.year;
    final december = DateTime(decemberYear, 12);
    final january = DateTime(decemberYear + 1, 1);
    final decemberLast = DateTime(decemberYear, 12, 31);
    final janSecond = DateTime(january.year, 1, 2);
    final start = DateTime(decemberYear, 12, 31, 23);
    when(() => repository.list('u1')).thenAnswer(
      (_) async => right([
        ScheduleEvent(
          id: 'night',
          title: 'Lịch giao năm',
          start: start,
          end: DateTime(january.year, 1, 1, 1),
        ),
        ScheduleEvent(
          id: 'midnight',
          title: 'Kết thúc lúc 00:00',
          start: start,
          end: january,
        ),
      ]),
    );
    await _openCalendar(tester, repository);

    final dateFormat = DateFormat('dd/MM/yyyy');
    final monthFormat = DateFormat('MM/yyyy');
    Finder dayCell(DateTime day, {bool marked = false}) =>
        find.bySemanticsLabel(
          'Ngày ${dateFormat.format(day)}${marked ? ', có sự kiện' : ''}',
        );

    await tester.tap(find.text('Tháng'));
    await tester.pumpAndSettle();
    expect(find.text(monthFormat.format(today)), findsOneWidget);
    final moves = today.month <= 6 ? today.month : 12 - today.month;
    final direction = today.month <= 6 ? 'Tháng trước' : 'Tháng sau';
    for (var i = 0; i < moves; i++) {
      await tester.tap(find.text(direction));
      await tester.pumpAndSettle();
    }
    expect(find.text(monthFormat.format(december)), findsOneWidget);
    expect(dayCell(decemberLast, marked: true), findsOneWidget);
    expect(dayCell(january, marked: true), findsNothing);

    await tester.tap(find.text('Tháng sau'));
    await tester.pumpAndSettle();
    expect(find.text(monthFormat.format(january)), findsOneWidget);
    expect(dayCell(january, marked: true), findsOneWidget);
    expect(dayCell(janSecond), findsOneWidget);
    const columns = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    expect(
      tester.getCenter(dayCell(january, marked: true)).dx,
      closeTo(tester.getCenter(find.text(columns[january.weekday - 1])).dx, 1),
    );

    await tester.tap(dayCell(january, marked: true));
    await tester.pumpAndSettle();
    expect(find.text(dateFormat.format(january)), findsOneWidget);
    expect(find.text('Ngày trước'), findsOneWidget);
    expect(find.text('Lịch giao năm'), findsOneWidget);
    expect(find.text('Kết thúc lúc 00:00'), findsNothing);

    await tester.tap(find.text('Tháng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tháng trước'));
    await tester.pumpAndSettle();
    expect(find.text(monthFormat.format(december)), findsOneWidget);
    await tester.tap(dayCell(decemberLast, marked: true));
    await tester.pumpAndSettle();
    expect(find.text(dateFormat.format(decemberLast)), findsOneWidget);
    expect(find.text('Kết thúc lúc 00:00'), findsOneWidget);
  });
  testWidgets('mở lần lặp và sửa hoặc xóa theo sự kiện gốc', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _Repository();
    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = DateUtils.addDaysToDate(today, -1);
    final start = DateTime(yesterday.year, yesterday.month, yesterday.day, 9);
    final end = DateTime(yesterday.year, yesterday.month, yesterday.day, 10);
    var event = ScheduleEvent(
      id: 'series',
      title: 'Ôn bài',
      start: start,
      end: end,
      repeat: ScheduleRepeat.daily,
    );
    when(() => repository.list('u1')).thenAnswer((_) async => right([event]));
    when(
      () => repository.update(
        userId: 'u1',
        eventId: 'series',
        title: 'Ôn bài',
        start: start,
        end: end,
        repeat: ScheduleRepeat.weekly,
      ),
    ).thenAnswer((_) async {
      event = ScheduleEvent(
        id: 'series',
        title: 'Ôn bài',
        start: start,
        end: end,
        repeat: ScheduleRepeat.weekly,
      );
      return right(event);
    });
    await _openCalendar(tester, repository);

    final dateFormat = DateFormat('dd/MM/yyyy');
    await tester.tap(find.text('Tháng'));
    await tester.pumpAndSettle();
    final markedDay = find.bySemanticsLabel(
      'Ngày ${dateFormat.format(today)}, có sự kiện',
    );
    expect(markedDay, findsOneWidget);
    await tester.tap(markedDay);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ôn bài'));
    await tester.pumpAndSettle();
    expect(find.text(dateFormat.format(today)), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);

    await tester.tap(find.text('Xóa'));
    await tester.pumpAndSettle();
    expect(find.text('Xóa cả chuỗi sự kiện?'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    verifyNever(() => repository.delete(userId: 'u1', eventId: 'series'));

    await tester.tap(find.text('Sửa'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Thay đổi áp dụng cho cả chuỗi.'),
      findsOneWidget,
    );
    expect(
      find.text(DateFormat('dd/MM/yyyy HH:mm').format(start)),
      findsOneWidget,
    );
    await tester.tap(find.text('Hằng ngày'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hằng tuần').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu sự kiện'));
    await tester.pumpAndSettle();
    verify(
      () => repository.update(
        userId: 'u1',
        eventId: 'series',
        title: 'Ôn bài',
        start: start,
        end: end,
        repeat: ScheduleRepeat.weekly,
      ),
    ).called(1);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Không có sự kiện trong ngày này.'), findsOneWidget);
  });
  testWidgets('lưu lịch hai tuần một lần, mở lần lặp rồi sửa và xóa cả chuỗi', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    registerFallbackValue(DateTime(2026));
    final repository = _Repository();
    final events = <ScheduleEvent>[];
    when(
      () => repository.list('u1'),
    ).thenAnswer((_) async => right(List.of(events)));
    when(
      () => repository.add(
        userId: 'u1',
        title: 'Ôn định kỳ',
        start: any(named: 'start'),
        end: any(named: 'end'),
        repeat: ScheduleRepeat.biweekly,
      ),
    ).thenAnswer((call) async {
      events.add(
        ScheduleEvent(
          id: 'series',
          title: 'Ôn định kỳ',
          repeat: ScheduleRepeat.biweekly,
          start: call.namedArguments[#start] as DateTime,
          end: call.namedArguments[#end] as DateTime,
        ),
      );
      return right(events.single);
    });
    when(
      () => repository.update(
        userId: 'u1',
        eventId: 'series',
        title: 'Ôn định kỳ mới',
        start: any(named: 'start'),
        end: any(named: 'end'),
        repeat: ScheduleRepeat.biweekly,
      ),
    ).thenAnswer((call) async {
      final original = events.single;
      expect(call.namedArguments[#start], original.start);
      expect(call.namedArguments[#end], original.end);
      final updated = ScheduleEvent(
        id: original.id,
        title: 'Ôn định kỳ mới',
        start: original.start,
        end: original.end,
        repeat: original.repeat,
      );
      events[0] = updated;
      return right(updated);
    });
    when(() => repository.delete(userId: 'u1', eventId: 'series')).thenAnswer((
      _,
    ) async {
      events.clear();
      return right(unit);
    });
    await _openCalendar(tester, repository);

    Future<void> tapText(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await tapText('Thêm sự kiện');
    await tester.enterText(_titleField, 'Ôn định kỳ');
    await tapText('Tiếp tục');
    await tapText('Không lặp');
    for (final repeat in ScheduleRepeat.values) {
      expect(find.text(repeat.label), findsWidgets);
    }
    await tapText('Hai tuần một lần');
    await tapText('Lưu sự kiện');
    expect(events, hasLength(1));
    expect(find.text('Ôn định kỳ'), findsOneWidget);

    await tapText('Tuần');
    await tapText('Tuần sau');
    await tapText('Ngày');
    expect(find.text('Ôn định kỳ'), findsNothing);
    await tapText('Tuần');
    await tapText('Tuần sau');
    await tapText('Ngày');
    expect(find.text('Ôn định kỳ'), findsOneWidget);
    await tapText('Ôn định kỳ');
    expect(find.text('Chi tiết sự kiện'), findsOneWidget);
    final occurrenceDay = DateUtils.addDaysToDate(events.single.start, 14);
    expect(
      find.text(DateFormat('dd/MM/yyyy').format(occurrenceDay)),
      findsOneWidget,
    );
    expect(
      find.text(DateFormat('HH:mm').format(events.single.start)),
      findsOneWidget,
    );

    await tapText('Sửa');
    expect(
      find.textContaining('Thay đổi áp dụng cho cả chuỗi.'),
      findsOneWidget,
    );
    expect(find.text('Hai tuần một lần'), findsOneWidget);
    await tester.enterText(_titleField, 'Ôn định kỳ mới');
    await tapText('Lưu sự kiện');
    expect(events, hasLength(1));
    expect(find.text('Ôn định kỳ mới'), findsOneWidget);
    expect(
      find.text(DateFormat('dd/MM/yyyy').format(occurrenceDay)),
      findsOneWidget,
    );

    await tapText('Xóa');
    expect(find.text('Xóa cả chuỗi sự kiện?'), findsOneWidget);
    await tapText('Xóa cả chuỗi');
    verify(() => repository.delete(userId: 'u1', eventId: 'series')).called(1);
    expect(events, isEmpty);
    expect(find.text('Lịch học & Thời khóa biểu'), findsOneWidget);
    expect(find.text('Không có sự kiện trong ngày này.'), findsOneWidget);
  });
  testWidgets('từ chối quyền vẫn lưu sự kiện và giữ mức nhắc đã chọn', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(
      ScheduleEvent(
        id: 'fallback',
        title: '',
        start: DateTime(2026),
        end: null,
      ),
    );
    final repository = _Repository();
    final notifications = _Notifications();
    final events = <ScheduleEvent>[];
    when(notifications.requestPermission).thenAnswer((_) async => false);
    when(
      () => repository.list('u1'),
    ).thenAnswer((_) async => right(List.of(events)));
    when(
      () => repository.add(
        userId: 'u1',
        title: 'Học nhóm',
        start: any(named: 'start'),
        end: any(named: 'end'),
        reminder: ScheduleReminder.fifteenMinutes,
      ),
    ).thenAnswer((call) async {
      final event = ScheduleEvent(
        id: 'reminder',
        title: 'Học nhóm',
        reminder: ScheduleReminder.fifteenMinutes,
        start: call.namedArguments[#start] as DateTime,
        end: call.namedArguments[#end] as DateTime,
      );
      events.add(event);
      return right(event);
    });
    await _openCalendar(
      tester,
      repository,
      reminders: ScheduleReminders(notifications, now: () => DateTime(2000)),
    );

    await tester.tap(find.text('Thêm sự kiện'));
    await tester.pumpAndSettle();
    await tester.enterText(_titleField, 'Học nhóm');
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(find.text('Nhắc trước'), findsOneWidget);
    await tester.tap(find.text('Tắt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15 phút').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu sự kiện'));
    await tester.pumpAndSettle();
    expect(find.text('Học nhóm'), findsOneWidget);
    expect(find.textContaining('Lời nhắc chưa được bật'), findsOneWidget);
    expect(events.single.reminder, ScheduleReminder.fifteenMinutes);
    verify(notifications.requestPermission).called(1);
    verifyNever(() => notifications.schedule(any(), any()));

    await tester.tap(find.text('Học nhóm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sửa'));
    await tester.pumpAndSettle();
    expect(find.text('15 phút'), findsOneWidget);
  });
  testWidgets('form giữ mức nhắc khi đổi giữa mọi kiểu lặp', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _Repository();
    final notifications = _Notifications();
    final now = DateTime.now();
    final original = ScheduleEvent(
      id: 'weekly',
      title: 'Ôn từ vựng',
      start: DateTime(now.year, now.month, now.day, 9),
      end: DateTime(now.year, now.month, now.day, 10),
      repeat: ScheduleRepeat.weekly,
      reminder: ScheduleReminder.thirtyMinutes,
    );
    when(
      () => repository.list('u1'),
    ).thenAnswer((_) async => right([original]));
    when(notifications.hasPermission).thenAnswer((_) async => false);
    await _openCalendar(
      tester,
      repository,
      reminders: ScheduleReminders(notifications),
    );

    Future<void> tapText(String value) async {
      await tester.tap(find.text(value).last);
      await tester.pumpAndSettle();
    }

    await tapText('Ôn từ vựng');
    await tapText('Sửa');
    expect(find.text('Nhắc trước'), findsOneWidget);
    expect(find.text('30 phút'), findsOneWidget);
    var current = ScheduleRepeat.weekly;
    for (final repeat in ScheduleRepeat.values.where(
      (repeat) => repeat != ScheduleRepeat.weekly,
    )) {
      await tapText(current.label);
      await tapText(repeat.label);
      expect(find.text('Nhắc trước'), findsOneWidget);
      expect(find.text('30 phút'), findsOneWidget);
      current = repeat;
    }
  });
  testWidgets('form thêm qua hai bước giữ và lưu ghi chú, màu và biểu tượng', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    registerFallbackValue(DateTime(2026));
    final repository = _Repository();
    final events = <ScheduleEvent>[];
    const metadata = ScheduleEventMetadata(
      notes: 'Mang giáo trình\nĐọc trước chương 2',
      colorHex: '#2E6D93',
      iconName: 'book',
    );
    when(
      () => repository.list('u1'),
    ).thenAnswer((_) async => right(List.of(events)));
    when(
      () => repository.add(
        userId: 'u1',
        title: 'Ôn chương 2',
        start: any(named: 'start'),
        end: any(named: 'end'),
        metadata: metadata,
      ),
    ).thenAnswer((call) async {
      final event = ScheduleEvent(
        id: 'with-metadata',
        title: 'Ôn chương 2',
        start: call.namedArguments[#start] as DateTime,
        end: call.namedArguments[#end] as DateTime,
        metadata: metadata,
      );
      events.add(event);
      return right(event);
    });
    await _openCalendar(tester, repository);

    Future<void> tapText(String value) async {
      await tester.tap(find.text(value).last);
      await tester.pumpAndSettle();
    }

    await tapText('Thêm sự kiện');
    expect(find.textContaining('Bước 1/2'), findsOneWidget);
    expect(find.text('Nhắc trước'), findsNothing);
    await tapText('Tiếp tục');
    expect(find.text('Vui lòng nhập tiêu đề.'), findsOneWidget);
    await tester.enterText(_titleField, 'Ôn chương 2');
    await tester.enterText(_notesField, metadata.notes);
    await tapText('Lịch');
    await tapText('Học tập');
    await tapText('Nâu');
    await tapText('Xanh dương');
    await tapText('Tiếp tục');
    expect(find.textContaining('Bước 2/2'), findsOneWidget);
    expect(find.text('Nhắc trước'), findsOneWidget);
    expect(events, isEmpty);
    await tapText('Quay lại');
    expect(
      tester.widget<TextField>(_notesField).controller!.text,
      metadata.notes,
    );
    expect(find.text('Học tập'), findsOneWidget);
    expect(find.text('Xanh dương'), findsOneWidget);
    await tapText('Tiếp tục');
    await tapText('Lưu sự kiện');
    expect(events.single.metadata, metadata);
    final eventIcon = find.byIcon(Icons.menu_book_outlined);
    expect(tester.widget<Icon>(eventIcon).color, const Color(0xFF2E6D93));
    await tapText('Ôn chương 2');
    expect(find.text(metadata.notes), findsOneWidget);
    await tapText('Sửa');
    expect(
      tester.widget<TextField>(_notesField).controller!.text,
      metadata.notes,
    );
    expect(find.text('Học tập'), findsOneWidget);
    expect(find.text('Xanh dương'), findsOneWidget);
  });
}

Future<void> _openCalendar(
  WidgetTester tester,
  ScheduleRepository repository, {
  ScheduleReminders? reminders,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(_AuthController.new),
        scheduleRepositoryProvider.overrideWithValue(repository),
        if (reminders != null)
          scheduleRemindersProvider.overrideWithValue(reminders),
      ],
      child: MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        home: const StudyCalendarScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
