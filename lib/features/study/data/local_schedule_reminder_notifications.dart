import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/schedule_event.dart';
import '../domain/schedule_reminders.dart';

class LocalScheduleReminderNotifications
    implements ScheduleReminderNotifications {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _initialize() async {
    if (_initialized) return;
    if (!_supported) {
      throw UnsupportedError('Thông báo lịch học cần Android hoặc iOS.');
    }
    _initialized =
        await _plugin.initialize(
          const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
            iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false,
            ),
          ),
        ) ==
        true;
    if (!_initialized) {
      throw StateError('Không thể khởi tạo thông báo lịch học.');
    }
  }

  @override
  Future<bool> requestPermission() async {
    await _initialize();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()!;
      if (await android.areNotificationsEnabled() == true) return true;
      return await android.requestNotificationsPermission() == true &&
          await android.areNotificationsEnabled() == true;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()!;
    return await ios.requestPermissions(alert: true, sound: true) == true;
  }

  String _payload(String eventId) => 'study-event:$eventId';

  @override
  Future<bool> hasPermission() async {
    if (!_supported) return false;
    await _initialize();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()!;
      return await android.areNotificationsEnabled() == true;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()!;
    return (await ios.checkPermissions())?.isEnabled == true;
  }

  @override
  Future<void> schedule(ScheduleEvent event, DateTime fireAt) async {
    await _initialize();
    final pending = await _plugin.pendingNotificationRequests();
    final payload = '${_payload(event.id)}:${fireAt.millisecondsSinceEpoch}';
    if (pending.any((notice) => notice.payload == payload)) return;
    if (defaultTargetPlatform == TargetPlatform.iOS && pending.length >= 64) {
      throw StateError('Đã đạt giới hạn lời nhắc chờ trên iOS.');
    }
    final occupied = pending.map((notice) => notice.id).toSet();
    var notificationId = 0x40000000;
    while (occupied.contains(notificationId)) {
      notificationId++;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final exactAllowed =
        await android?.canScheduleExactNotifications() ?? false;
    await _plugin.zonedSchedule(
      notificationId,
      event.title,
      'Sự kiện bắt đầu sau ${event.reminder.minutes} phút.',
      tz.TZDateTime.from(fireAt, tz.UTC),
      const NotificationDetails(
        android: AndroidNotificationDetails('study_reminders', 'Nhắc lịch học'),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: exactAllowed
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  @override
  Future<void> cancel(String eventId) async {
    if (!_supported) return;
    await _initialize();
    final requests = await _plugin.pendingNotificationRequests();
    final prefix = _payload(eventId);
    for (final request in requests.where(
      (request) =>
          request.payload == prefix ||
          (request.payload?.startsWith('$prefix:') ?? false),
    )) {
      await _plugin.cancel(request.id);
    }
  }
}
