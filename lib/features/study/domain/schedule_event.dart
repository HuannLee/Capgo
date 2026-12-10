import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';

enum ScheduleRepeat {
  none('none', 'Không lặp'),
  daily('daily', 'Hằng ngày'),
  weekdays('weekdays', 'Ngày thường'),
  weekends('weekends', 'Cuối tuần'),
  weekly('weekly', 'Hằng tuần', intervalDays: 7),
  biweekly('biweekly', 'Hai tuần một lần', intervalDays: 14),
  monthly('monthly', 'Hằng tháng', intervalMonths: 1),
  quarterly('quarterly', 'Mỗi 3 tháng', intervalMonths: 3),
  semiannually('semiannually', 'Mỗi 6 tháng', intervalMonths: 6),
  yearly('yearly', 'Hằng năm', intervalMonths: 12);

  const ScheduleRepeat(
    this.storageValue,
    this.label, {
    this.intervalDays = 1,
    this.intervalMonths = 0,
  });

  final String storageValue;
  final String label;
  final int intervalDays;
  final int intervalMonths;

  static ScheduleRepeat fromStorage(Object? value) => values.firstWhere(
    (repeat) => repeat.storageValue == value,
    orElse: () => none,
  );

  bool _matchesWeekday(DateTime candidate) => switch (this) {
    weekdays => candidate.weekday <= DateTime.friday,
    weekends => candidate.weekday >= DateTime.saturday,
    _ => true,
  };
}

enum ScheduleReminder {
  off(0, 'Tắt'),
  fiveMinutes(5, '5 phút'),
  fifteenMinutes(15, '15 phút'),
  thirtyMinutes(30, '30 phút');

  const ScheduleReminder(this.minutes, this.label);

  final int minutes;
  final String label;

  static ScheduleReminder fromStorage(Object? value) => values.firstWhere(
    (reminder) => reminder.minutes == value,
    orElse: () => off,
  );
}

class ScheduleEventMetadata extends Equatable {
  const ScheduleEventMetadata({
    this.notes = '',
    this.colorHex = '#A77751',
    this.iconName = 'calendar',
  });

  final String notes;
  final String colorHex;
  final String iconName;

  @override
  List<Object?> get props => [notes, colorHex, iconName];
}

class ScheduleEvent extends Equatable {
  const ScheduleEvent({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    this.repeat = ScheduleRepeat.none,
    this.reminder = ScheduleReminder.off,
    this.metadata = const ScheduleEventMetadata(),
  });

  final String id;
  final String title;
  final DateTime start;
  final DateTime? end;
  final ScheduleRepeat repeat;
  final ScheduleReminder reminder;
  final ScheduleEventMetadata metadata;

  bool occursOn(DateTime day) => occurrencesOn(day).isNotEmpty;

  Iterable<ScheduleOccurrence> occurrencesOn(DateTime day) sync* {
    final localDay = day.toLocal();
    final dayStart = DateTime(localDay.year, localDay.month, localDay.day);
    final nextDay = DateTime(localDay.year, localDay.month, localDay.day + 1);
    final origin = start.toLocal();
    if (!origin.isBefore(nextDay)) return;

    if (repeat == ScheduleRepeat.none) {
      final occurrence = occurrenceAt(0);
      if (occurrence._overlaps(dayStart, nextDay)) yield occurrence;
      return;
    }

    // Compare calendar dates in UTC to keep daylight-saving changes out of the day count.
    final originDate = _dateIndex(origin);
    final dayOffset = _dateIndex(dayStart).difference(originDate).inDays;
    final endOffset = _dateIndex(
      end?.toLocal() ?? origin,
    ).difference(originDate).inDays;
    final earliestOffset = (dayOffset - endOffset).clamp(0, dayOffset);
    for (final offset in _occurrenceOffsets(
      originDate,
      earliestOffset,
      through: dayOffset,
    )) {
      final occurrence = occurrenceAt(offset);
      if (occurrence._overlaps(dayStart, nextDay)) yield occurrence;
    }
  }

  Iterable<ScheduleOccurrence> occurrencesStartingOnOrAfter(DateTime day) {
    final originDate = _dateIndex(start.toLocal());
    final offset = _dateIndex(day.toLocal()).difference(originDate).inDays;
    return _occurrenceOffsets(
      originDate,
      offset < 0 ? 0 : offset,
    ).map(occurrenceAt);
  }

  Iterable<int> _occurrenceOffsets(
    DateTime originDate,
    int from, {
    int? through,
  }) sync* {
    if (repeat == ScheduleRepeat.none) {
      if (from == 0) yield 0;
      return;
    }

    final monthStep = repeat.intervalMonths;
    if (monthStep > 0) {
      final earliest = originDate.add(Duration(days: from));
      final monthsSinceOrigin =
          (earliest.year - originDate.year) * 12 +
          earliest.month -
          originDate.month;
      final last = through == null
          ? null
          : originDate.add(Duration(days: through));
      for (
        var months = monthsSinceOrigin ~/ monthStep * monthStep;
        ;
        months += monthStep
      ) {
        final month = DateTime.utc(originDate.year, originDate.month + months);
        if (last != null && month.isAfter(last)) return;

        final candidate = DateTime.utc(month.year, month.month, originDate.day);
        // Dart normalizes an invalid date into the following month.
        if (candidate.month != month.month || candidate.isBefore(earliest)) {
          continue;
        }
        if (last != null && candidate.isAfter(last)) return;
        yield candidate.difference(originDate).inDays;
      }
    }

    final step = repeat.intervalDays;
    final firstOffset = (from + step - 1) ~/ step * step;
    for (
      var offset = firstOffset;
      through == null || offset <= through;
      offset += step
    ) {
      final candidate = originDate.add(Duration(days: offset));
      if (repeat._matchesWeekday(candidate)) yield offset;
    }
  }

  ScheduleOccurrence occurrenceAt(int dayOffset) {
    final offset = repeat == ScheduleRepeat.none ? 0 : dayOffset;
    final originalStart = start.toLocal();
    final originalEnd = end?.toLocal();
    final occurrenceStart = offset == 0
        ? originalStart
        : _shiftDays(originalStart, offset);
    var occurrenceEnd = originalEnd == null || offset == 0
        ? originalEnd
        : _shiftDays(originalEnd, offset);
    // A skipped clock hour can normalize both times to the same instant.
    if (offset != 0 &&
        occurrenceEnd != null &&
        !occurrenceEnd.isAfter(occurrenceStart)) {
      occurrenceEnd = occurrenceStart.add(
        originalEnd!.difference(originalStart),
      );
    }
    return ScheduleOccurrence(
      event: this,
      dayOffset: offset,
      start: occurrenceStart,
      end: occurrenceEnd,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    start,
    end,
    repeat,
    reminder,
    metadata,
  ];
}

class ScheduleOccurrence {
  const ScheduleOccurrence({
    required this.event,
    required this.dayOffset,
    required this.start,
    required this.end,
  });

  final ScheduleEvent event;
  final int dayOffset;
  final DateTime start;
  final DateTime? end;

  bool _overlaps(DateTime dayStart, DateTime nextDay) {
    final occurrenceEnd = end;
    return start.isBefore(nextDay) &&
        (occurrenceEnd == null
            ? !start.isBefore(dayStart)
            : occurrenceEnd.isAfter(dayStart));
  }
}

Iterable<ScheduleOccurrence> scheduleOccurrencesOn(
  Iterable<ScheduleEvent> events,
  DateTime day,
) => events.expand((event) => event.occurrencesOn(day));

DateTime _dateIndex(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

DateTime _shiftDays(DateTime value, int offset) => DateTime(
  value.year,
  value.month,
  value.day + offset,
  value.hour,
  value.minute,
  value.second,
  value.millisecond,
  value.microsecond,
);

abstract interface class ScheduleRepository {
  Future<Either<Failure, List<ScheduleEvent>>> list(String userId);

  Future<Either<Failure, ScheduleEvent>> add({
    required String userId,
    required String title,
    required DateTime start,
    required DateTime end,
    ScheduleRepeat repeat = ScheduleRepeat.none,
    ScheduleReminder reminder = ScheduleReminder.off,
    ScheduleEventMetadata metadata = const ScheduleEventMetadata(),
  });

  Future<Either<Failure, ScheduleEvent>> update({
    required String userId,
    required String eventId,
    required String title,
    required DateTime start,
    required DateTime end,
    ScheduleRepeat repeat = ScheduleRepeat.none,
    ScheduleReminder reminder = ScheduleReminder.off,
    ScheduleEventMetadata metadata = const ScheduleEventMetadata(),
  });

  Future<Either<Failure, Unit>> delete({
    required String userId,
    required String eventId,
  });
}

class AddScheduleEvent {
  const AddScheduleEvent(this._repository);

  final ScheduleRepository _repository;

  Future<Either<Failure, ScheduleEvent>> call({
    required String userId,
    required String title,
    required DateTime start,
    required DateTime end,
    ScheduleRepeat repeat = ScheduleRepeat.none,
    ScheduleReminder reminder = ScheduleReminder.off,
    ScheduleEventMetadata metadata = const ScheduleEventMetadata(),
  }) async {
    final trimmedTitle = title.trim();
    final failure = _validate(trimmedTitle, start, end);
    if (failure != null) return left(failure);
    return _repository.add(
      userId: userId,
      title: trimmedTitle,
      start: start,
      end: end,
      repeat: repeat,
      reminder: reminder,
      metadata: metadata,
    );
  }
}

class UpdateScheduleEvent {
  const UpdateScheduleEvent(this._repository);

  final ScheduleRepository _repository;

  Future<Either<Failure, ScheduleEvent>> call({
    required String userId,
    required String eventId,
    required String title,
    required DateTime start,
    required DateTime end,
    ScheduleRepeat repeat = ScheduleRepeat.none,
    ScheduleReminder reminder = ScheduleReminder.off,
    ScheduleEventMetadata metadata = const ScheduleEventMetadata(),
  }) async {
    final trimmedTitle = title.trim();
    final failure = _validate(trimmedTitle, start, end);
    if (failure != null) return left(failure);
    return _repository.update(
      userId: userId,
      eventId: eventId,
      title: trimmedTitle,
      start: start,
      end: end,
      repeat: repeat,
      reminder: reminder,
      metadata: metadata,
    );
  }
}

ValidationFailure? _validate(String title, DateTime start, DateTime end) {
  if (title.isEmpty) return const ValidationFailure('Vui lòng nhập tiêu đề.');
  if (!end.isAfter(start)) {
    return const ValidationFailure('Giờ kết thúc phải sau giờ bắt đầu.');
  }
  return null;
}
