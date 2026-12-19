import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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

part 'calendar_preview.dart';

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
  testWidgets('Lịch cuộn trên màn hình nhỏ, chữ lớn và giao diện tối', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 480);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final repo = _Repository();
    when(
      () => repo.list('u1'),
    ).thenAnswer((_) async => right(<ScheduleEvent>[]));
    await _openCalendar(tester, repo);
    for (final label in ['Tuần', 'Tháng', 'Ngày']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byTooltip('Thêm sự kiện'));
    await tester.pumpAndSettle();
    await tester.enterText(_titleField, 'Lịch học');
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lặp lại'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  if (const bool.fromEnvironment('CALENDAR_PREVIEW')) {
    _previews();
    testWidgets('05.02 PNG', (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.padding = FakeViewPadding(top: 92, bottom: 130);
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        final fonts = FontLoader('Roboto');
        final files = Platform.isWindows
            ? ['C:/Windows/Fonts/segoeui.ttf', 'C:/Windows/Fonts/segoeuib.ttf']
            : ['assets/documents/roboto-regular.ttf'];
        for (final path in files) {
          fonts.addFont(File(path).readAsBytes().then(ByteData.sublistView));
        }
        await fonts.load();
      });
      final repository = _Repository();
      final day = DateTime(2026, 10, 14);
      final events = [
        for (final e in [
          ('Thiết kế UI/UX', 450, 540, '#A77751', 'Phòng A204'),
          ('Ôn bài ở thư viện', 630, 690, '#367451', 'Tầng 2'),
          ('Học nhóm CapGo', 840, 930, '#AD4C53', 'Thư viện · Nhóm UI/UX'),
        ])
          ScheduleEvent(
            id: e.$1,
            title: e.$1,
            start: day.add(Duration(minutes: e.$2)),
            end: day.add(Duration(minutes: e.$3)),
            metadata: ScheduleEventMetadata(colorHex: e.$4, notes: e.$5),
          ),
      ];
      when(() => repository.list('u1')).thenAnswer((_) async => right(events));
      await _openCalendar(
        tester,
        repository,
        now: () => DateTime(2026, 10, 14, 9, 41),
      );
      expect(find.text('Thứ Tư, 14 tháng 10'), findsOneWidget);
      expect(find.text('3 lịch hẹn'), findsOneWidget);
      double center(String label) => tester.getCenter(find.text(label)).dy;
      final origin = center('07:00');
      expect(origin, closeTo(306, 2));
      for (int h = 8; h <= 15; h++) {
        expect(
          center('${h.toString().padLeft(2, '0')}:00'),
          closeTo(origin + 49 * (h - 7), 0.1),
        );
      }
      expect(center('09:41'), closeTo(origin + 49 * 161 / 60, 2));
      for (final event in events) {
        final card = tester.getRect(
          find
              .ancestor(
                of: find.text(event.title),
                matching: find.byType(Material),
              )
              .first,
        );
        final end = event.end!;
        for (final point in [(card.top, event.start), (card.bottom, end)]) {
          expect(
            point.$1,
            closeTo(
              origin + 49 * (point.$2.hour - 7 + point.$2.minute / 60),
              2,
            ),
          );
        }
        final fmt = DateFormat('HH:mm');
        for (final label in [
          event.title,
          '${fmt.format(event.start)} – ${fmt.format(end)}',
        ]) {
          final text = find.text(label);
          final rect = tester.getRect(text);
          expect(
            card.contains(rect.topLeft) && card.contains(rect.bottomRight),
            isTrue,
          );
          expect(rect.bottom, lessThan(779));
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: text, matching: find.byType(RichText)),
          );
          expect(paragraph.didExceedMaxLines, isFalse);
        }
      }
      expect(tester.takeException(), isNull);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first,
      );
      expect(boundary.size, const Size(390, 844));
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/ui-preview/05.02.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    });
  }

  testWidgets(
    'Ngày đặt lịch trùng cạnh nhau và cập nhật vạch giờ khi đổi ngày',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _Repository();
      final day = DateUtils.dateOnly(DateTime.now());
      const title =
          'Thảo luận phương án triển khai đồ án nhóm với giảng viên hướng dẫn';
      when(() => repository.list('u1')).thenAnswer(
        (_) async => right([
          for (final label in [title, 'Lịch trùng'])
            ScheduleEvent(
              id: label,
              title: label,
              start: day.add(const Duration(hours: 8)),
              end: day.add(const Duration(hours: 9, minutes: 30)),
            ),
        ]),
      );
      await _openCalendar(tester, repository);
      final left = tester.getRect(find.text(title));
      final rightCard = tester.getRect(find.text('Lịch trùng'));
      expect(left.right, lessThan(rightCard.left));
      expect(left.top, rightCard.top);
      expect(find.byKey(const ValueKey('day-now')), findsOneWidget);
      await selectDay(tester, DateUtils.addDaysToDate(day, 1));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('day-now')), findsNothing);
      expect(find.text('0 lịch hẹn'), findsOneWidget);
    },
  );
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
    await tester.tap(find.text('Chỉnh sửa'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(_titleField).controller?.text, 'Học nhóm');
    final format = DateFormat('dd/MM/yyyy HH:mm');
    expect(find.text(format.format(start)), findsOneWidget);
    expect(find.text(format.format(end)), findsOneWidget);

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
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xóa sự kiện'));
      await tester.pumpAndSettle();
      expect(find.text('Xóa sự kiện?'), findsOneWidget);
    }

    final confirm = find.descendant(
      of: find.byType(Dialog),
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
    expect(find.text('Lịch của bạn'), findsOneWidget);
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
    expect(find.bySemanticsLabel(format.format(today)), findsOneWidget);
    expect(find.text('Qua đêm'), findsOneWidget);
    expect(find.text('Lịch cũ'), findsOneWidget);
    expect(find.text('Kết thúc lúc nửa đêm'), findsNothing);
    expect(find.text('Lịch ngày mai'), findsNothing);

    await selectDay(tester, yesterday);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(format.format(yesterday)), findsOneWidget);
    expect(find.text('Qua đêm'), findsOneWidget);
    expect(find.text('Kết thúc lúc nửa đêm'), findsOneWidget);
    expect(find.text('Lịch cũ'), findsNothing);

    await selectDay(tester, today);
    await tester.pumpAndSettle();
    await selectDay(tester, tomorrow);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(format.format(tomorrow)), findsOneWidget);
    expect(find.text('Lịch ngày mai'), findsOneWidget);
    expect(find.text('Qua đêm'), findsNothing);

    await tester.tap(find.byTooltip('Thêm sự kiện'));
    await tester.pumpAndSettle();
    await tester.enterText(_titleField, 'Lịch ngày mai');
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Ngày ${format.format(tomorrow)}'),
      findsOneWidget,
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
        find.bySemanticsLabel('$weekday, ${format.format(day)}');
    final overnight = find.text('Học xuyên đêm');
    await tester.tap(find.text('Tuần'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        '${format.format(monday)} – ${format.format(sunday)}',
      ),
      findsOneWidget,
    );
    expect(heading('Thứ Hai', monday), findsOneWidget);
    expect(
      tester.getTopLeft(heading('Chủ nhật', sunday)).dy,
      lessThan(tester.getTopLeft(overnight).dy),
    );
    expect(find.text('Kết thúc lúc 00:00'), findsOneWidget);
    expect(find.text('Lịch thứ Hai'), findsNothing);

    await tester.tap(find.byTooltip('Tuần sau'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        '${format.format(nextMonday)} – ${format.format(nextSunday)}',
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(overnight);
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(overnight).dx,
      lessThan(
        tester
            .getCenter(
              heading('Thứ Ba', DateUtils.addDaysToDate(nextMonday, 1)),
            )
            .dx,
      ),
    );

    expect(find.text('Kết thúc lúc 00:00'), findsNothing);
    expect(find.text('Lịch thứ Hai'), findsOneWidget);

    await tester.tap(overnight);
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết sự kiện'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tuần trước'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        '${format.format(monday)} – ${format.format(sunday)}',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Ngày'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(format.format(today)), findsOneWidget);
    expect(find.text('CN'), findsOneWidget);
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
    Finder monthHeading(DateTime date) =>
        find.text('Tháng ${date.month}, ${date.year}');
    Finder dayCell(DateTime day, {bool marked = false}) =>
        find.bySemanticsLabel(
          'Ngày ${dateFormat.format(day)}${marked ? ', có sự kiện' : ''}',
        );

    await tester.tap(find.text('Tháng'));
    await tester.pumpAndSettle();
    expect(monthHeading(today), findsNWidgets(2));
    final moves = today.month <= 6 ? today.month : 12 - today.month;
    final direction = today.month <= 6 ? 'Tháng trước' : 'Tháng sau';
    for (var i = 0; i < moves; i++) {
      await tester.tap(find.byTooltip(direction));
      await tester.pumpAndSettle();
    }
    expect(monthHeading(december), findsNWidgets(2));
    expect(dayCell(decemberLast, marked: true), findsOneWidget);
    expect(dayCell(january, marked: true), findsNothing);

    await tester.tap(find.byTooltip('Tháng sau'));
    await tester.pumpAndSettle();
    expect(monthHeading(january), findsNWidgets(2));
    expect(dayCell(january, marked: true), findsOneWidget);
    expect(dayCell(janSecond), findsOneWidget);
    const columns = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    expect(
      tester.getCenter(dayCell(january, marked: true)).dx,
      closeTo(tester.getCenter(find.text(columns[january.weekday - 1])).dx, 1),
    );

    await tester.tap(dayCell(january, marked: true));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('^${dateFormat.format(january)}')),
      findsOneWidget,
    );
    expect(find.text('CN'), findsOneWidget);
    expect(find.text('Lịch giao năm'), findsOneWidget);
    expect(find.text('Kết thúc lúc 00:00'), findsNothing);

    await tester.tap(find.text('Tháng'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tháng trước'));
    await tester.pumpAndSettle();
    expect(monthHeading(december), findsNWidgets(2));
    await tester.tap(dayCell(decemberLast, marked: true));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('^${dateFormat.format(decemberLast)}')),
      findsOneWidget,
    );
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
    await tester.ensureVisible(find.text('Ôn bài'));
    await tester.tap(find.text('Ôn bài'));
    await tester.pumpAndSettle();
    expect(find.text(dateFormat.format(today)), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);

    await tester.tap(find.text('Xóa sự kiện'));
    await tester.pumpAndSettle();
    expect(find.text('Xóa cả chuỗi sự kiện?'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    verifyNever(() => repository.delete(userId: 'u1', eventId: 'series'));

    await tester.tap(find.text('Chỉnh sửa'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Thay đổi áp dụng cho cả chuỗi.'),
      findsOneWidget,
    );
    expect(
      find.text(DateFormat('dd/MM/yyyy HH:mm').format(start)),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Hằng ngày'));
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
    expect(find.text('0 lịch hẹn'), findsOneWidget);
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
      final target = find.text(label).evaluate().isEmpty
          ? find.byTooltip(label)
          : find.text(label).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Thêm sự kiện'));
    await tester.pumpAndSettle();
    await tester.enterText(_titleField, 'Ôn định kỳ');
    await tapText('Tiếp tục');
    await tapText('Không lặp');
    for (final repeat in ScheduleRepeat.values) {
      expect(find.text(repeat.label), findsWidgets);
    }
    await tapText('Hai tuần một lần');
    await tapText('Thêm sự kiện');
    await tapText('Hoàn tất');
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
    await tester.ensureVisible(find.text('Ôn định kỳ'));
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

    await tapText('Chỉnh sửa');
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

    await tapText('Xóa sự kiện');
    expect(find.text('Xóa cả chuỗi sự kiện?'), findsOneWidget);
    await tapText('Xóa cả chuỗi');
    verify(() => repository.delete(userId: 'u1', eventId: 'series')).called(1);
    expect(events, isEmpty);
    expect(find.text('Lịch của bạn'), findsOneWidget);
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

    await tester.tap(find.byTooltip('Thêm sự kiện'));
    await tester.pumpAndSettle();
    await tester.enterText(_titleField, 'Học nhóm');
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(find.text('Nhắc trước'), findsOneWidget);
    await tester.ensureVisible(find.text('Tắt'));
    await tester.tap(find.text('Tắt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15 phút').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thêm sự kiện').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hoàn tất'));
    await tester.pumpAndSettle();
    expect(find.text('Học nhóm'), findsOneWidget);
    expect(find.textContaining('Lời nhắc chưa được bật'), findsOneWidget);
    expect(events.single.reminder, ScheduleReminder.fifteenMinutes);
    verify(notifications.requestPermission).called(1);
    verifyNever(() => notifications.schedule(any(), any()));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Học nhóm'));
    await tester.tap(find.text('Học nhóm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chỉnh sửa'));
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
      final target = find.text(value).evaluate().isEmpty
          ? find.byTooltip(value)
          : find.text(value).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tapText('Ôn từ vựng');
    await tapText('Chỉnh sửa');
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
      final target = find.text(value).evaluate().isEmpty
          ? find.byTooltip(value)
          : find.text(value).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Thêm sự kiện'));
    await tester.pumpAndSettle();
    expect(_titleField, findsOneWidget);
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
    expect(find.text('Lặp lại'), findsOneWidget);
    expect(find.text('Nhắc trước'), findsOneWidget);
    expect(events, isEmpty);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(_notesField).controller!.text,
      metadata.notes,
    );
    expect(find.byTooltip('Học tập'), findsOneWidget);
    expect(find.byTooltip('Xanh dương'), findsOneWidget);
    await tapText('Tiếp tục');
    await tapText('Thêm sự kiện');
    await tapText('Hoàn tất');
    final eventCard = find
        .ancestor(of: find.text('Ôn chương 2'), matching: find.byType(Material))
        .first;
    expect(
      tester.widget<Material>(eventCard).color,
      Color.alphaBlend(const Color(0x2A2E6D93), const Color(0xfffffaf4)),
    );
    expect(events.single.metadata, metadata);
    await tester.ensureVisible(find.text('Ôn chương 2'));
    await tapText('Ôn chương 2');
    expect(find.text(metadata.notes), findsOneWidget);
    await tapText('Chỉnh sửa');
    expect(
      tester.widget<TextField>(_notesField).controller!.text,
      metadata.notes,
    );
    expect(find.byTooltip('Học tập'), findsOneWidget);
    expect(find.byTooltip('Xanh dương'), findsOneWidget);
  });
}

Future<void> _openCalendar(
  WidgetTester tester,
  ScheduleRepository repository, {
  ScheduleReminders? reminders,
  DateTime Function() now = DateTime.now,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(_AuthController.new),
        scheduleRepositoryProvider.overrideWithValue(repository),
        if (reminders != null)
          scheduleRemindersProvider.overrideWithValue(reminders),
      ],
      child: RepaintBoundary(
        key: const ValueKey('preview-root'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          darkTheme: ThemeData.dark(),
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          home: StudyCalendarScreen(now: now),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> selectDay(WidgetTester tester, DateTime day) async {
  final target = find.text('${day.day}');
  if (target.evaluate().isEmpty) {
    await tester.fling(
      find.text('T4'),
      Offset(day.weekday == 1 ? -200 : 200, 0),
      800,
    );
    await tester.pumpAndSettle();
  }
  await tester.tap(target);
}
