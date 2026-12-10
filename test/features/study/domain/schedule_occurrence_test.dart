import 'package:capgo/features/study/domain/schedule_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Ngày thường bỏ qua cuối tuần nhưng giữ phần lịch tối thứ Sáu', () {
    final series = _series(
      ScheduleRepeat.weekdays,
      DateTime(2026, 12, 11, 23),
      end: DateTime(2026, 12, 12, 1),
    );
    expect(
      series.occurrencesOn(DateTime(2026, 12, 12)).single.start,
      series.start,
    );
    expect(series.occursOn(DateTime(2026, 12, 13)), isFalse);
    expect(
      series.occurrencesOn(DateTime(2026, 12, 14)).single.start,
      DateTime(2026, 12, 14, 23),
    );
  });

  test('Cuối tuần chỉ bắt đầu lịch vào thứ Bảy hoặc Chủ nhật', () {
    final series = _series(
      ScheduleRepeat.weekends,
      DateTime(2026, 12, 11, 23),
      end: DateTime(2026, 12, 12, 1),
    );
    expect(series.occursOn(DateTime(2026, 12, 11)), isFalse);
    expect(
      series.occurrencesOn(DateTime(2026, 12, 12)).single.start,
      DateTime(2026, 12, 12, 23),
    );
    expect(
      series.occurrencesOn(DateTime(2026, 12, 14)).single.start,
      DateTime(2026, 12, 13, 23),
    );
    expect(series.occursOn(DateTime(2026, 12, 15)), isFalse);
  });

  test('Hai tuần một lần bỏ qua tuần xen kẽ', () {
    final series = _series(ScheduleRepeat.biweekly, DateTime(2026, 12, 11, 9));
    expect(series.occursOn(DateTime(2026, 12, 11)), isTrue);
    expect(series.occursOn(DateTime(2026, 12, 18)), isFalse);
    expect(
      series.occurrencesOn(DateTime(2026, 12, 25)).single.start,
      DateTime(2026, 12, 25, 9),
    );
    expect(series.occursOn(DateTime(2027, 1, 1)), isFalse);
  });

  test('Hằng tháng ngày 31 bỏ qua tháng ngắn và giữ lịch qua đêm', () {
    final series = _series(
      ScheduleRepeat.monthly,
      DateTime(2026, 1, 31, 23),
      end: DateTime(2026, 2, 1, 1),
    );
    expect(series.occursOn(DateTime(2026, 2, 1)), isTrue);
    expect(series.occursOn(DateTime(2026, 2, 28)), isFalse);
    expect(series.occursOn(DateTime(2026, 3, 1)), isFalse);
    expect(
      series.occurrencesOn(DateTime(2026, 4, 1)).single.start,
      DateTime(2026, 3, 31, 23),
    );
    expect(series.occursOn(DateTime(2026, 4, 30)), isFalse);
  });

  test('Mỗi 3 tháng giữ mốc tháng gốc sau khi bỏ qua tháng ngắn', () {
    final series = _series(ScheduleRepeat.quarterly, DateTime(2026, 1, 31, 9));
    expect(series.occursOn(DateTime(2026, 3, 31)), isFalse);
    expect(series.occursOn(DateTime(2026, 4, 30)), isFalse);
    expect(
      series.occurrencesOn(DateTime(2026, 7, 31)).single.start,
      DateTime(2026, 7, 31, 9),
    );
    expect(series.occursOn(DateTime(2027, 1, 31)), isTrue);
  });

  test('Mỗi 6 tháng đi qua năm mới theo mốc gốc', () {
    final series = _series(
      ScheduleRepeat.semiannually,
      DateTime(2026, 8, 15, 9),
    );
    expect(series.occursOn(DateTime(2027, 1, 15)), isFalse);
    expect(
      series.occurrencesOn(DateTime(2027, 2, 15)).single.start,
      DateTime(2027, 2, 15, 9),
    );
    expect(series.occursOn(DateTime(2027, 5, 15)), isFalse);
    expect(series.occursOn(DateTime(2027, 8, 15)), isTrue);
  });

  test('Hằng năm ngày 29/2 chỉ xuất hiện vào năm nhuận', () {
    final series = _series(ScheduleRepeat.yearly, DateTime(2096, 2, 29, 9));
    expect(series.occursOn(DateTime(2096, 2, 29)), isTrue);
    expect(series.occursOn(DateTime(2097, 2, 28)), isFalse);
    expect(series.occursOn(DateTime(2100, 2, 28)), isFalse);
    expect(series.occursOn(DateTime(2100, 3, 1)), isFalse);
    expect(
      series.occurrencesOn(DateTime(2104, 2, 29)).single.start,
      DateTime(2104, 2, 29, 9),
    );
  });

  test('lặp hằng ngày từ ngày gốc và giữ giờ địa phương', () {
    final series = ScheduleEvent(
      id: 'daily',
      title: 'Ôn bài',
      start: DateTime(2026, 3, 7, 9, 15),
      end: DateTime(2026, 3, 7, 10, 30),
      repeat: ScheduleRepeat.daily,
    );

    expect(series.occurrencesOn(DateTime(2026, 3, 6)), isEmpty);
    expect(series.occurrencesOn(DateTime(2026, 3, 7)).single.dayOffset, 0);
    final occurrence = series.occurrencesOn(DateTime(2026, 3, 9)).single;
    expect(occurrence.event, same(series));
    expect(occurrence.dayOffset, 2);
    expect(occurrence.start, DateTime(2026, 3, 9, 9, 15));
    expect(occurrence.end, DateTime(2026, 3, 9, 10, 30));
  });

  test('lặp hằng tuần qua đêm và qua ranh giới tháng', () {
    final series = ScheduleEvent(
      id: 'weekly',
      title: 'Học nhóm',
      start: DateTime(2028, 12, 24, 23, 30),
      end: DateTime(2028, 12, 25, 1),
      repeat: ScheduleRepeat.weekly,
    );

    final sunday = series.occurrencesOn(DateTime(2028, 12, 31)).single;
    final monday = series.occurrencesOn(DateTime(2029, 1, 1)).single;
    expect(sunday.dayOffset, 7);
    expect(monday.dayOffset, sunday.dayOffset);
    expect(monday.start, DateTime(2028, 12, 31, 23, 30));
    expect(monday.end, DateTime(2029, 1, 1, 1));
    expect(series.occurrencesOn(DateTime(2029, 1, 2)), isEmpty);
  });

  test('không tính lần trước khi kết thúc đúng nửa đêm', () {
    final series = ScheduleEvent(
      id: 'midnight',
      title: 'Ôn tối',
      start: DateTime(2026, 12, 10, 23),
      end: DateTime(2026, 12, 11),
      repeat: ScheduleRepeat.daily,
    );

    final occurrence = series.occurrencesOn(DateTime(2026, 12, 11)).single;
    expect(occurrence.start, DateTime(2026, 12, 11, 23));
  });

  test('bản ghi cũ thiếu giờ kết thúc hoặc quy tắc chỉ xuất hiện một lần', () {
    final old = ScheduleEvent(
      id: 'legacy',
      title: 'Lịch cũ',
      start: DateTime(2026, 12, 11, 9),
      end: null,
      repeat: ScheduleRepeat.fromStorage(null),
    );

    expect(ScheduleRepeat.fromStorage('none'), ScheduleRepeat.none);
    expect(ScheduleRepeat.fromStorage('daily'), ScheduleRepeat.daily);
    expect(ScheduleRepeat.fromStorage('weekly'), ScheduleRepeat.weekly);
    expect(old.occurrencesOn(DateTime(2026, 12, 11)).single.end, isNull);
    expect(old.occurrencesOn(DateTime(2026, 12, 12)), isEmpty);
  });
}

ScheduleEvent _series(ScheduleRepeat repeat, DateTime start, {DateTime? end}) =>
    ScheduleEvent(
      id: repeat.storageValue,
      title: repeat.label,
      start: start,
      end: end ?? start.add(const Duration(hours: 1)),
      repeat: ScheduleRepeat.fromStorage(repeat.storageValue),
    );
