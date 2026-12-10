import 'schedule_event.dart';

abstract interface class ScheduleReminderNotifications {
  Future<bool> requestPermission();
  Future<bool> hasPermission();
  Future<void> schedule(ScheduleEvent event, DateTime fireAt);
  Future<void> cancel(String eventId);
}

class ScheduleReminders {
  ScheduleReminders(
    this._notifications, {
    DateTime Function() now = DateTime.now,
  }) : _now = now;

  final ScheduleReminderNotifications _notifications;
  final DateTime Function() _now;
  Future<void> _operation = Future.value();

  Future<T> _sequentially<T>(Future<T> Function() task) {
    final result = _operation.then((_) => task());
    _operation = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<String?> afterSave(
    ScheduleEvent event, {
    ScheduleEvent? previous,
  }) => _sequentially(() async {
    final enabled = _enabled(event);
    try {
      if (previous != null &&
          (enabled || previous.reminder != ScheduleReminder.off)) {
        await _notifications.cancel(event.id);
      }
      if (!enabled) return null;

      if (_upcoming(event).isEmpty) {
        return 'Đã lưu sự kiện. Thời điểm nhắc đã qua.';
      }
      if (!await _notifications.requestPermission()) {
        return 'Đã lưu sự kiện. Lời nhắc chưa được bật vì ứng dụng chưa có quyền thông báo.';
      }
      await _queueUpcoming(event);
      return null;
    } catch (_) {
      return 'Đã lưu sự kiện. Không thể cập nhật lời nhắc trên thiết bị.';
    }
  });

  Future<String?> afterDelete(String eventId) => _sequentially(() async {
    try {
      await _notifications.cancel(eventId);
      return null;
    } catch (_) {
      return 'Đã xóa sự kiện. Không thể hủy lời nhắc trên thiết bị.';
    }
  });

  Future<void> refreshSeries(
    Future<List<ScheduleEvent>> Function() loadEvents,
  ) => _sequentially(() async {
    try {
      final series = (await loadEvents()).where(
        (event) => event.repeat != ScheduleRepeat.none && _enabled(event),
      );
      if (series.isEmpty || !await _notifications.hasPermission()) return;
      for (final event in series) {
        await _queueUpcoming(event);
      }
    } catch (_) {
      // Keep existing alarms and retry silently when the calendar resumes.
    }
  });

  bool _enabled(ScheduleEvent event) => event.reminder != ScheduleReminder.off;

  Future<void> _queueUpcoming(ScheduleEvent event) async {
    // Calendar-component triggers can fire before the series starts. Queue
    // absolute dates and replenish them when the calendar opens or resumes.
    for (final fireAt in _upcoming(event).take(4)) {
      await _notifications.schedule(event, fireAt);
    }
  }

  Iterable<DateTime> _upcoming(ScheduleEvent event) sync* {
    final now = _now();
    final lead = Duration(minutes: event.reminder.minutes);
    for (final occurrence in event.occurrencesStartingOnOrAfter(
      now.add(lead),
    )) {
      final fireAt = occurrence.start.subtract(lead);
      if (fireAt.isAfter(now)) yield fireAt;
    }
  }
}
