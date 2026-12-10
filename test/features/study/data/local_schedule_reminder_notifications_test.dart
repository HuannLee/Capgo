import 'package:capgo/features/study/data/local_schedule_reminder_notifications.dart';
import 'package:capgo/features/study/domain/schedule_event.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'gửi mốc tuyệt đối, tránh trùng và hủy mọi thông báo đúng chuỗi',
    () async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      const channel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        messenger.setMockMethodCallHandler(channel, null);
      });
      final pending = <Map<String, Object?>>[
        {'id': 1, 'payload': 'study-event:series'},
        {'id': 2, 'payload': 'study-event:series-other:100'},
      ];
      final scheduled = <Map<Object?, Object?>>[];
      final cancelled = <int>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'initialize':
            return true;
          case 'canScheduleExactNotifications':
            return false;
          case 'pendingNotificationRequests':
            return pending;
          case 'zonedSchedule':
            final arguments = call.arguments as Map<Object?, Object?>;
            scheduled.add(arguments);
            pending.add({
              'id': arguments['id'],
              'payload': arguments['payload'],
            });
          case 'cancel':
            cancelled.add(
              (call.arguments as Map<Object?, Object?>)['id'] as int,
            );
        }
        return null;
      });

      final gateway = LocalScheduleReminderNotifications();
      final fireAt = DateTime(2099, 12, 31, 23, 50);
      final event = ScheduleEvent(
        id: 'series',
        title: 'Ôn bài',
        start: fireAt.add(const Duration(minutes: 15)),
        end: null,
        repeat: ScheduleRepeat.daily,
        reminder: ScheduleReminder.fifteenMinutes,
      );
      await gateway.schedule(event, fireAt);
      await gateway.schedule(event, fireAt);
      await gateway.schedule(event, fireAt.add(const Duration(days: 1)));
      expect(scheduled, hasLength(2));
      expect(scheduled.first['timeZoneName'], 'UTC');
      expect(
        DateTime.parse(scheduled.first['scheduledDateTimeISO8601'] as String),
        fireAt.toUtc(),
      );
      expect(scheduled.first.containsKey('matchDateTimeComponents'), isFalse);
      await gateway.cancel(event.id);
      expect(cancelled, [1, ...scheduled.map((arguments) => arguments['id'])]);
    },
  );
}
