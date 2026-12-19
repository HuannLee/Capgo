import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart' show Either, Left, Unit;
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/local_schedule_reminder_notifications.dart';
import '../../domain/schedule_event.dart';
import '../../domain/schedule_reminders.dart';
import '../providers/study_schedule_providers.dart';
import '../widgets/schedule_event_appearance.dart';
import 'study_event_detail_screen.dart';

import 'schedule_ui.dart';
part 'study_calendar_day.dart';
part 'study_calendar_period.dart';
part 'study_calendar_form.dart';

final scheduleRemindersProvider = Provider<ScheduleReminders>(
  (_) => ScheduleReminders(LocalScheduleReminderNotifications()),
);

final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
final _timeFormat = DateFormat('HH:mm');
final _dateFormat = DateFormat('dd/MM/yyyy');
const _weekdays = [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ nhật',
];
const _shortWeekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

enum _CalendarView {
  day('Ngày'),
  week('Tuần'),
  month('Tháng');

  const _CalendarView(this.label);

  final String label;
}

class StudyCalendarScreen extends ConsumerStatefulWidget {
  const StudyCalendarScreen({super.key, this.now = DateTime.now});

  final DateTime Function() now;

  @override
  ConsumerState<StudyCalendarScreen> createState() =>
      _StudyCalendarScreenState();
}

class _StudyCalendarScreenState extends ConsumerState<StudyCalendarScreen> {
  late final AppLifecycleListener _lifecycle;
  late DateTime _selectedDay = DateUtils.dateOnly(widget.now());
  _CalendarView _view = _CalendarView.day;

  @override
  void initState() {
    super.initState();
    final user = authControllerProvider.select((state) => state.user?.id);
    ref.listenManual(
      user,
      (_, userId) => _refreshReminders(userId),
      fireImmediately: true,
    );
    _lifecycle = AppLifecycleListener(
      onResume: () => _refreshReminders(ref.read(user)),
    );
  }

  void _refreshReminders(String? userId) {
    if (userId == null) return;
    final repository = ref.read(scheduleRepositoryProvider);
    unawaited(
      ref.read(scheduleRemindersProvider).refreshSeries(() async {
        if (!mounted || ref.read(authControllerProvider).user?.id != userId) {
          return [];
        }
        final result = await repository.list(userId);
        if (!mounted || ref.read(authControllerProvider).user?.id != userId) {
          return [];
        }
        return result.match((_) => [], (events) => events);
      }),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  DateTime get _weekStart => DateUtils.addDaysToDate(
    _selectedDay,
    DateTime.monday - _selectedDay.weekday,
  );

  void _movePeriod(int offset) {
    setState(() {
      if (_view == _CalendarView.month) {
        final month = DateUtils.addMonthsToMonthDate(_selectedDay, offset);
        final lastDay = DateUtils.getDaysInMonth(month.year, month.month);
        _selectedDay = DateTime(
          month.year,
          month.month,
          _selectedDay.day.clamp(1, lastDay),
        );
        return;
      }
      final step = _view == _CalendarView.week ? DateTime.daysPerWeek : 1;
      _selectedDay = DateUtils.addDaysToDate(_selectedDay, offset * step);
    });
  }

  Future<ScheduleEvent?> _editEvent(
    BuildContext context,
    String userId,
    ScheduleEvent event,
  ) async {
    final updateEvent = UpdateScheduleEvent(
      ref.read(scheduleRepositoryProvider),
    );
    final saved = await Navigator.of(context).push<ScheduleEvent>(
      MaterialPageRoute(
        builder: (_) => _EventForm(
          initialEvent: event,
          reminders: ref.read(scheduleRemindersProvider),
          onSave: (title, start, end, repeat, reminder, metadata) async {
            if (ref.read(authControllerProvider).user?.id != userId) {
              return const Left(
                AuthFailure(
                  'Phiên đăng nhập đã thay đổi. Vui lòng mở lại lịch.',
                ),
              );
            }
            return updateEvent(
              userId: userId,
              eventId: event.id,
              title: title,
              start: start,
              end: end,
              repeat: repeat,
              reminder: reminder,
              metadata: metadata,
            );
          },
        ),
      ),
    );
    if (context.mounted && saved != null) {
      ref.invalidate(scheduleEventsProvider(userId));
    }
    return saved;
  }

  Future<Either<Failure, Unit>> _deleteEvent(
    BuildContext context,
    String userId,
    String eventId,
  ) async {
    if (ref.read(authControllerProvider).user?.id != userId) {
      return const Left(
        AuthFailure('Phiên đăng nhập đã thay đổi. Vui lòng mở lại lịch.'),
      );
    }
    final reminders = ref.read(scheduleRemindersProvider);
    final result = await ref
        .read(scheduleRepositoryProvider)
        .delete(userId: userId, eventId: eventId);
    if (result.isRight()) {
      final warning = await reminders.afterDelete(eventId);
      if (context.mounted) {
        ref.invalidate(scheduleEventsProvider(userId));
        if (warning != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(warning)));
        }
      }
    }
    return result;
  }

  List<ScheduleOccurrence> _occurrencesForDay(
    List<ScheduleEvent> events,
    DateTime day,
  ) =>
      scheduleOccurrencesOn(events, day).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    if (userId == null) {
      return Scaffold(
        backgroundColor: canvas,
        appBar: AppBar(
          backgroundColor: canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Lịch học & Thời khóa biểu',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: textPrimary,
            ),
          ),
        ),
        body: Center(
          child: Text(
            'Vui lòng đăng nhập để xem lịch học.',
            style: TextStyle(fontSize: 14, color: secondaryText),
          ),
        ),
      );
    }

    final provider = scheduleEventsProvider(userId);
    final schedule = ref.watch(provider);
    Widget loadError(String message) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: secondaryText),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => ref.invalidate(provider),
              style: TextButton.styleFrom(foregroundColor: primary),
              child: const Text(
                'Thử lại',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );

    Future<void> addEventForm() async {
      final addEvent = AddScheduleEvent(ref.read(scheduleRepositoryProvider));
      final saved = await Navigator.of(context).push<ScheduleEvent>(
        MaterialPageRoute(
          builder: (_) => _EventForm(
            initialDay: _selectedDay,
            now: widget.now,
            reminders: ref.read(scheduleRemindersProvider),
            onSave: (title, start, end, repeat, reminder, metadata) => addEvent(
              userId: userId,
              title: title,
              start: start,
              end: end,
              repeat: repeat,
              reminder: reminder,
              metadata: metadata,
            ),
          ),
        ),
      );
      if (context.mounted && saved != null) {
        setState(() {
          _selectedDay = DateUtils.dateOnly(saved.start.toLocal());
          _view = _CalendarView.day;
        });
        ref.invalidate(provider);
      }
    }

    void open(ScheduleOccurrence occurrence) {
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (detailContext) => StudyEventDetailScreen(
            event: occurrence.event,
            occurrenceDayOffset: occurrence.dayOffset,
            onEdit: (current) => _editEvent(detailContext, userId, current),
            onDelete: (id) => _deleteEvent(detailContext, userId, id),
          ),
        ),
      );
    }

    void select(DateTime date) => setState(() => _selectedDay = date);

    return Scaffold(
      backgroundColor: context.paper,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: context.ink, letterSpacing: 0),
            child: LayoutBuilder(
              builder: (context, box) {
                final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
                final content = Column(
                  children: [
                    _CalendarHeader(
                      _selectedDay,
                      (date) => setState(() => _selectedDay = date),
                      (mode) => setState(() => _view = mode),
                      addEventForm,
                      _view,
                    ),
                    Expanded(
                      child: schedule.when(
                        loading: () => const Center(
                          child: CircularProgressIndicator(color: _brown),
                        ),
                        error: (_, _) => loadError('Không thể tải lịch học.'),
                        data: (result) => result.match(
                          (failure) => loadError(failure.message),
                          (events) => switch (_view) {
                            _CalendarView.week => _Week(
                              _weekStart,
                              _selectedDay,
                              (date) => _occurrencesForDay(events, date),
                              select,
                              _movePeriod,
                              open,
                            ),
                            _CalendarView.month => _Month(
                              _selectedDay,
                              (date) => _occurrencesForDay(events, date),
                              select,
                              _movePeriod,
                              open,
                              () => setState(() => _view = _CalendarView.day),
                            ),
                            _CalendarView.day => _Timeline(
                              widget.now,
                              _selectedDay,
                              _occurrencesForDay(events, _selectedDay),
                              open,
                              key: ValueKey(_selectedDay),
                            ),
                          },
                        ),
                      ),
                    ),
                  ],
                );
                final minHeight =
                    (_view == _CalendarView.day ? 360.0 : 285.0) *
                    scale.clamp(1, 3);
                if (box.maxHeight >= minHeight) {
                  return content;
                }
                return SingleChildScrollView(
                  child: SizedBox(height: minHeight, child: content),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
