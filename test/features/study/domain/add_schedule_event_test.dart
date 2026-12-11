import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/features/study/domain/schedule_event.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockScheduleRepository extends Mock implements ScheduleRepository {}

void main() {
  final start = DateTime(2026, 12, 11, 9);
  final end = DateTime(2026, 12, 11, 10);
  late _MockScheduleRepository repository;
  late AddScheduleEvent addEvent;

  setUp(() {
    repository = _MockScheduleRepository();
    addEvent = AddScheduleEvent(repository);
  });

  test('từ chối tiêu đề chỉ chứa khoảng trắng', () async {
    final result = await addEvent(
      userId: 'u1',
      title: '  ',
      start: start,
      end: end,
    );

    expect(
      result.getLeft().toNullable(),
      const ValidationFailure('Vui lòng nhập tiêu đề.'),
    );
    verifyZeroInteractions(repository);
  });

  for (final invalidEnd in [
    start,
    start.subtract(const Duration(minutes: 1)),
  ]) {
    test('từ chối giờ kết thúc $invalidEnd khi bắt đầu lúc $start', () async {
      final result = await addEvent(
        userId: 'u1',
        title: 'Học nhóm',
        start: start,
        end: invalidEnd,
      );

      expect(
        result.getLeft().toNullable(),
        const ValidationFailure('Giờ kết thúc phải sau giờ bắt đầu.'),
      );
      verifyZeroInteractions(repository);
    });
  }

  test('lưu tiêu đề, cả hai mốc giờ và quy tắc lặp', () async {
    final event = ScheduleEvent(
      id: 'e1',
      title: 'Học nhóm',
      start: start,
      end: end,
      repeat: ScheduleRepeat.weekly,
    );
    when(
      () => repository.add(
        userId: 'u1',
        title: 'Học nhóm',
        start: start,
        end: end,
        repeat: ScheduleRepeat.weekly,
      ),
    ).thenAnswer((_) async => right(event));

    final result = await addEvent(
      userId: 'u1',
      title: ' Học nhóm ',
      start: start,
      end: end,
      repeat: ScheduleRepeat.weekly,
    );

    expect(result.isRight(), isTrue);
    verify(
      () => repository.add(
        userId: 'u1',
        title: 'Học nhóm',
        start: start,
        end: end,
        repeat: ScheduleRepeat.weekly,
      ),
    ).called(1);
  });
}
