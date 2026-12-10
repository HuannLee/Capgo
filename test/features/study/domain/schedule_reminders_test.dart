import 'package:capgo/features/study/domain/schedule_event.dart';
import 'package:capgo/features/study/domain/schedule_reminders.dart';
import 'package:flutter_test/flutter_test.dart';

class _Notifications implements ScheduleReminderNotifications {
  bool allowed = true;
  final calls = <Object>[];

  @override
  Future<bool> hasPermission() async {
    calls.add('check');
    return allowed;
  }

  @override
  Future<bool> requestPermission() async {
    calls.add('request');
    return allowed;
  }

  @override
  Future<void> schedule(ScheduleEvent event, DateTime fireAt) async {
    calls.add((event.id, fireAt));
  }

  @override
  Future<void> cancel(String eventId) async {
    calls.add(('cancel', eventId));
  }
}

void main() {
  final now = DateTime(2026, 12, 11, 8);
  final start = DateTime(2026, 12, 11, 10);
  late _Notifications notifications;
  late ScheduleReminders reminders;

  ScheduleEvent event(
    ScheduleReminder reminder, {
    DateTime? startsAt,
    ScheduleRepeat repeat = ScheduleRepeat.none,
  }) => ScheduleEvent(
    id: 'e1',
    title: 'Học nhóm',
    start: startsAt ?? start,
    end: (startsAt ?? start).add(const Duration(hours: 1)),
    reminder: reminder,
    repeat: repeat,
  );

  setUp(() {
    notifications = _Notifications();
    reminders = ScheduleReminders(notifications, now: () => now);
  });

  test('tạo lịch đặt đúng giờ theo từng mức nhắc', () async {
    for (final reminder in [
      ScheduleReminder.fiveMinutes,
      ScheduleReminder.fifteenMinutes,
      ScheduleReminder.thirtyMinutes,
    ]) {
      expect(await reminders.afterSave(event(reminder)), isNull);
      expect(notifications.calls, [
        'request',
        ('e1', start.subtract(Duration(minutes: reminder.minutes))),
      ]);
      notifications.calls.clear();
    }
  });

  test('đổi giờ và đổi mức đều hủy lời nhắc cũ trước khi đặt lại', () async {
    final original = event(ScheduleReminder.fiveMinutes);
    final changedTime = event(
      ScheduleReminder.fiveMinutes,
      startsAt: DateTime(2026, 12, 11, 11),
    );
    expect(await reminders.afterSave(changedTime, previous: original), isNull);
    expect(notifications.calls, [
      ('cancel', 'e1'),
      'request',
      ('e1', DateTime(2026, 12, 11, 10, 55)),
    ]);
    notifications.calls.clear();
    final changedLevel = event(
      ScheduleReminder.thirtyMinutes,
      startsAt: changedTime.start,
    );
    expect(
      await reminders.afterSave(changedLevel, previous: changedTime),
      isNull,
    );
    expect(notifications.calls, [
      ('cancel', 'e1'),
      'request',
      ('e1', DateTime(2026, 12, 11, 10, 30)),
    ]);
  });

  test('chọn Tắt chỉ hủy các thông báo của chuỗi', () async {
    final previous = event(
      ScheduleReminder.fifteenMinutes,
      repeat: ScheduleRepeat.monthly,
    );
    expect(
      await reminders.afterSave(
        event(ScheduleReminder.off, repeat: ScheduleRepeat.monthly),
        previous: previous,
      ),
      isNull,
    );
    expect(notifications.calls, [('cancel', 'e1')]);
  });

  test('đổi kiểu lặp hủy mốc cũ rồi đặt mốc theo quy tắc mới', () async {
    final previous = event(
      ScheduleReminder.fifteenMinutes,
      repeat: ScheduleRepeat.weekly,
    );
    final updated = event(
      ScheduleReminder.fifteenMinutes,
      repeat: ScheduleRepeat.monthly,
    );
    expect(await reminders.afterSave(updated, previous: previous), isNull);
    expect(notifications.calls, [
      ('cancel', 'e1'),
      'request',
      ('e1', DateTime(2026, 12, 11, 9, 45)),
      ('e1', DateTime(2027, 1, 11, 9, 45)),
      ('e1', DateTime(2027, 2, 11, 9, 45)),
      ('e1', DateTime(2027, 3, 11, 9, 45)),
    ]);
  });

  test('xóa sự kiện hủy đúng lời nhắc', () async {
    expect(await reminders.afterDelete('e1'), isNull);
    expect(notifications.calls, [('cancel', 'e1')]);
  });

  test('Hằng ngày bắt đầu từ ngày gốc dù còn nhiều ngày nữa', () async {
    final series = event(
      ScheduleReminder.fiveMinutes,
      repeat: ScheduleRepeat.daily,
      startsAt: DateTime(2026, 12, 16, 10),
    );
    expect(await reminders.afterSave(series), isNull);
    expect(notifications.calls, [
      'request',
      for (var day = 16; day <= 19; day++)
        ('e1', DateTime(2026, 12, day, 9, 55)),
    ]);
  });

  test('Hằng ngày bỏ qua cả mốc nhắc bằng giờ hiện tại', () async {
    final series = event(
      ScheduleReminder.thirtyMinutes,
      repeat: ScheduleRepeat.daily,
      startsAt: DateTime(2026, 11, 1, 8, 30),
    );
    expect(await reminders.afterSave(series), isNull);
    expect(notifications.calls[1], ('e1', DateTime(2026, 12, 12, 8)));
  });

  test('Hằng tuần giữ đúng ngày trong tuần của chuỗi đã bắt đầu', () async {
    final series = event(
      ScheduleReminder.fifteenMinutes,
      repeat: ScheduleRepeat.weekly,
      startsAt: DateTime(2026, 11, 5, 10),
    );
    expect(await reminders.afterSave(series), isNull);
    expect(notifications.calls, [
      'request',
      ('e1', DateTime(2026, 12, 17, 9, 45)),
      ('e1', DateTime(2026, 12, 24, 9, 45)),
      ('e1', DateTime(2026, 12, 31, 9, 45)),
      ('e1', DateTime(2027, 1, 7, 9, 45)),
    ]);
  });

  test(
    'lời nhắc qua nửa đêm giữ đúng ngày hôm trước của từng lần lặp',
    () async {
      for (final repeat in [ScheduleRepeat.daily, ScheduleRepeat.weekly]) {
        final series = event(
          ScheduleReminder.fifteenMinutes,
          repeat: repeat,
          startsAt: DateTime(2027, 1, 1, 0, 5),
        );
        notifications.calls.clear();
        reminders = ScheduleReminders(
          notifications,
          now: () => DateTime(2026, 12, 31, 23, 45),
        );
        expect(await reminders.afterSave(series), isNull);
        expect(notifications.calls[1], ('e1', DateTime(2026, 12, 31, 23, 50)));
        expect(notifications.calls[2], (
          'e1',
          DateTime(2027, 1, repeat.intervalDays, 23, 50),
        ));

        notifications.calls.clear();
        reminders = ScheduleReminders(
          notifications,
          now: () => DateTime(2026, 12, 31, 23, 55),
        );
        expect(await reminders.afterSave(series), isNull);
        expect(notifications.calls[1], (
          'e1',
          DateTime(2027, 1, repeat.intervalDays, 23, 50),
        ));
      }
    },
  );

  test(
    'sửa chuỗi hủy mọi mốc cũ rồi đặt các mốc mới theo giờ và mức nhắc',
    () async {
      final original = event(
        ScheduleReminder.fiveMinutes,
        repeat: ScheduleRepeat.weekly,
      );
      final changed = event(
        ScheduleReminder.thirtyMinutes,
        repeat: ScheduleRepeat.weekly,
        startsAt: DateTime(2026, 12, 11, 11),
      );
      expect(await reminders.afterSave(changed, previous: original), isNull);
      expect(notifications.calls.take(3), [
        ('cancel', 'e1'),
        'request',
        ('e1', DateTime(2026, 12, 11, 10, 30)),
      ]);
      notifications.calls.clear();
      expect(await reminders.afterDelete(changed.id), isNull);
      expect(notifications.calls, [('cancel', 'e1')]);
    },
  );

  test(
    'mở lịch bổ sung mốc lặp tương lai mà không xin quyền lần nữa',
    () async {
      final series = event(
        ScheduleReminder.fiveMinutes,
        repeat: ScheduleRepeat.weekly,
      );
      await reminders.refreshSeries(() async => [series]);
      expect(notifications.calls.first, 'check');
      expect(notifications.calls[1], ('e1', DateTime(2026, 12, 11, 9, 55)));
      expect(notifications.calls, hasLength(5));

      notifications.allowed = false;
      notifications.calls.clear();
      await reminders.refreshSeries(() async => [series]);
      expect(notifications.calls, ['check']);
    },
  );

  final recurrenceCases = [
    (
      repeat: ScheduleRepeat.weekdays,
      origin: DateTime(2026, 12, 11, 0, 5),
      starts: [
        for (var day = 14; day <= 17; day++) DateTime(2026, 12, day, 0, 5),
      ],
    ),
    (
      repeat: ScheduleRepeat.weekends,
      origin: DateTime(2026, 12, 11, 10),
      starts: [
        for (final day in [12, 13, 19, 20]) DateTime(2026, 12, day, 10),
      ],
    ),
    (
      repeat: ScheduleRepeat.biweekly,
      origin: DateTime(2026, 11, 27, 10),
      starts: [
        DateTime(2026, 12, 11, 10),
        DateTime(2026, 12, 25, 10),
        DateTime(2027, 1, 8, 10),
        DateTime(2027, 1, 22, 10),
      ],
    ),
    (
      repeat: ScheduleRepeat.monthly,
      origin: DateTime(2026, 1, 31, 10),
      starts: [
        DateTime(2026, 12, 31, 10),
        for (final month in [1, 3, 5]) DateTime(2027, month, 31, 10),
      ],
    ),
    (
      repeat: ScheduleRepeat.quarterly,
      origin: DateTime(2026, 1, 31, 10),
      starts: [
        for (final month in [1, 7, 10]) DateTime(2027, month, 31, 10),
        DateTime(2028, 1, 31, 10),
      ],
    ),
    (
      repeat: ScheduleRepeat.semiannually,
      origin: DateTime(2026, 1, 31, 10),
      starts: [
        for (final year in [2027, 2028]) ...[
          DateTime(year, 1, 31, 10),
          DateTime(year, 7, 31, 10),
        ],
      ],
    ),
    (
      repeat: ScheduleRepeat.yearly,
      origin: DateTime(2096, 2, 29, 10),
      starts: [
        for (final year in [2096, 2104, 2108, 2112]) DateTime(year, 2, 29, 10),
      ],
    ),
  ];
  for (final data in recurrenceCases) {
    test(
      '${data.repeat.label} chỉ đặt bốn mốc của các lần xuất hiện hợp lệ',
      () async {
        final series = event(
          ScheduleReminder.fifteenMinutes,
          repeat: data.repeat,
          startsAt: data.origin,
        );
        for (final expected in data.starts) {
          expect(series.occurrencesOn(expected).single.start, expected);
        }
        expect(await reminders.afterSave(series), isNull);
        expect(notifications.calls, [
          'request',
          for (final start in data.starts)
            ('e1', start.subtract(const Duration(minutes: 15))),
        ]);
      },
    );
  }

  test('từ chối quyền báo chưa bật lời nhắc và không đặt thông báo', () async {
    notifications.allowed = false;
    expect(
      await reminders.afterSave(event(ScheduleReminder.fiveMinutes)),
      contains('chưa có quyền thông báo'),
    );
    expect(notifications.calls, ['request']);
  });

  test('mặc định tắt và không đặt lời nhắc cho thời điểm đã qua', () async {
    expect(ScheduleReminder.fromStorage(null), ScheduleReminder.off);
    expect(await reminders.afterSave(event(ScheduleReminder.off)), isNull);
    expect(
      await reminders.afterSave(
        event(ScheduleReminder.thirtyMinutes, startsAt: now),
      ),
      contains('Thời điểm nhắc đã qua'),
    );
    expect(notifications.calls, isEmpty);
  });
}
