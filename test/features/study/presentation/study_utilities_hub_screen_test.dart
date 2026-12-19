import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:capgo/features/study/domain/schedule_event.dart';
import 'package:capgo/features/study/presentation/providers/study_schedule_providers.dart';
import 'package:capgo/features/study/presentation/screens/study_utilities_hub_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _Repository extends Mock implements ScheduleRepository {}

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
  setUpAll(() => registerFallbackValue(DateTime(2026)));

  testWidgets('Tiện ích hiển thị 0 khi không có lần xuất hiện hôm nay', (
    tester,
  ) async {
    final repository = _Repository();
    final today = DateUtils.dateOnly(DateTime.now());
    when(() => repository.list('u1')).thenAnswer(
      (_) async => right([
        ScheduleEvent(
          id: 'tomorrow',
          title: 'Lịch ngày mai',
          start: DateUtils.addDaysToDate(today, 1),
          end: null,
        ),
        ScheduleEvent(
          id: 'midnight',
          title: 'Kết thúc lúc 00:00',
          start: today.subtract(const Duration(hours: 1)),
          end: today,
        ),
      ]),
    );

    await _openHub(tester, repository);

    _expectTodayCount(0);
    verify(() => repository.list('u1')).called(1);
  });

  testWidgets('Tiện ích cập nhật lịch hôm nay sau khi thêm, sửa và xóa', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _Repository();
    final today = DateUtils.dateOnly(DateTime.now());
    final recurringStart = DateTime(today.year, today.month, today.day - 1, 9);
    final recurringEnd = DateTime(today.year, today.month, today.day - 1, 10);
    final events = [
      ScheduleEvent(
        id: 'daily',
        title: 'Ôn mỗi ngày',
        start: recurringStart,
        end: recurringEnd,
        repeat: ScheduleRepeat.daily,
      ),
      ScheduleEvent(
        id: 'overnight',
        title: 'Lịch qua đêm',
        start: DateTime(today.year, today.month, today.day - 8, 23),
        end: DateTime(today.year, today.month, today.day - 7, 1),
        repeat: ScheduleRepeat.weekly,
      ),
    ];
    when(
      () => repository.list('u1'),
    ).thenAnswer((_) async => right(List.of(events)));
    when(
      () => repository.add(
        userId: 'u1',
        title: 'Học nhóm',
        start: any(named: 'start'),
        end: any(named: 'end'),
      ),
    ).thenAnswer((call) async {
      final event = ScheduleEvent(
        id: 'new',
        title: 'Học nhóm',
        start: call.namedArguments[#start] as DateTime,
        end: call.namedArguments[#end] as DateTime,
      );
      events.add(event);
      return right(event);
    });
    when(
      () => repository.update(
        userId: 'u1',
        eventId: 'daily',
        title: 'Ôn mỗi ngày',
        start: recurringStart,
        end: recurringEnd,
        repeat: ScheduleRepeat.weekly,
      ),
    ).thenAnswer((_) async {
      final event = ScheduleEvent(
        id: 'daily',
        title: 'Ôn mỗi ngày',
        start: recurringStart,
        end: recurringEnd,
        repeat: ScheduleRepeat.weekly,
      );
      events[0] = event;
      return right(event);
    });
    when(() => repository.delete(userId: 'u1', eventId: 'new')).thenAnswer((
      _,
    ) async {
      events.removeWhere((event) => event.id == 'new');
      return right(unit);
    });

    await _openHub(tester, repository);
    _expectTodayCount(2);

    Future<void> tap(String label) async {
      final finder = find.text(label).evaluate().isEmpty
          ? find.byTooltip(label)
          : find.text(label).last;
      if (finder.hitTestable().evaluate().isEmpty) {
        await tester.ensureVisible(finder);
      }
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> back() async {
      await Navigator.of(tester.element(find.byType(Scaffold).last)).maybePop();
      await tester.pumpAndSettle();
    }

    await tap('Lịch học & Thời khóa biểu');
    expect(find.text('Ôn mỗi ngày'), findsOneWidget);
    expect(find.text('Lịch qua đêm'), findsOneWidget);
    await tap('Thêm sự kiện');
    await tester.enterText(
      find.byKey(const ValueKey('schedule-event-title')),
      'Học nhóm',
    );
    await tap('Tiếp tục');
    await tap('Thêm sự kiện');
    await tap('Hoàn tất');
    await back();
    _expectTodayCount(3);

    await tap('Lịch học & Thời khóa biểu');
    await tap('Ôn mỗi ngày');
    await tap('Chỉnh sửa');
    await tap('Hằng ngày');
    await tap('Hằng tuần');
    await tap('Lưu sự kiện');
    await back();
    await back();
    _expectTodayCount(2);

    await tap('Lịch học & Thời khóa biểu');
    await tap('Học nhóm');
    await tap('Xóa sự kiện');
    await tap('Xóa');
    await back();
    _expectTodayCount(1);
  });
}

void _expectTodayCount(int count) {
  expect(
    find.descendant(
      of: find.byKey(const ValueKey('today-appointment-count')),
      matching: find.text('$count'),
    ),
    findsOneWidget,
  );
  expect(
    find.text(
      count == 0 ? 'Hôm nay chưa có lịch hẹn' : 'Hôm nay có $count lịch hẹn',
    ),
    findsOneWidget,
  );
}

Future<void> _openHub(
  WidgetTester tester,
  ScheduleRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(_AuthController.new),
        scheduleRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        home: const StudyUtilitiesHubScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
