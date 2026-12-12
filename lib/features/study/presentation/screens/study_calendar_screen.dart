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

final scheduleRemindersProvider = Provider<ScheduleReminders>(
  (_) => ScheduleReminders(LocalScheduleReminderNotifications()),
);

final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
final _timeFormat = DateFormat('HH:mm');
final _dateFormat = DateFormat('dd/MM/yyyy');
final _monthFormat = DateFormat('MM/yyyy');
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
  const StudyCalendarScreen({super.key});

  @override
  ConsumerState<StudyCalendarScreen> createState() =>
      _StudyCalendarScreenState();
}

class _StudyCalendarScreenState extends ConsumerState<StudyCalendarScreen> {
  late final AppLifecycleListener _lifecycle;
  DateTime _selectedDay = DateUtils.dateOnly(DateTime.now());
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

  String get _periodLabel => switch (_view) {
    _CalendarView.day => _dateFormat.format(_selectedDay),
    _CalendarView.week =>
      '${_dateFormat.format(_weekStart)} – ${_dateFormat.format(DateUtils.addDaysToDate(_weekStart, 6))}',
    _CalendarView.month => _monthFormat.format(_selectedDay),
  };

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

  Widget _eventTile(
    BuildContext context,
    String userId,
    ScheduleOccurrence occurrence,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final event = occurrence.event;
    final end = occurrence.end;
    final start = occurrence.start;
    final range = end == null
        ? _timeFormat.format(start)
        : DateUtils.isSameDay(start, end)
        ? '${_timeFormat.format(start)} – ${_timeFormat.format(end)}'
        : '${_dateTimeFormat.format(start)} – ${_dateTimeFormat.format(end)}';
    final accent = scheduleEventColor(event.metadata.colorHex) ?? primary;

    return Material(
      key: ValueKey((event.id, occurrence.dayOffset)),
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (detailContext) => StudyEventDetailScreen(
              event: event,
              occurrenceDayOffset: occurrence.dayOffset,
              onEdit: (current) => _editEvent(detailContext, userId, current),
              onDelete: (eventId) =>
                  _deleteEvent(detailContext, userId, eventId),
            ),
          ),
        ),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.2 : 0.13),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Icon(
            scheduleEventIcon(event.metadata.iconName),
            size: 20,
            color: accent,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: secondaryText,
        ),
        title: Text(
          event.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            range,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: secondaryText,
            ),
          ),
        ),
      ),
    );
  }

  Widget _weekView(String userId, List<ScheduleEvent> events) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final monday = _weekStart;
    final today = DateUtils.dateOnly(DateTime.now());

    return ListView.builder(
      key: ValueKey(monday),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
      itemCount: DateTime.daysPerWeek,
      itemBuilder: (context, index) {
        final day = DateUtils.addDaysToDate(monday, index);
        final isToday = DateUtils.isSameDay(day, today);
        final dayEvents = _occurrencesForDay(events, day);
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (isToday) ...[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                  ],
                  Expanded(
                    child: Text(
                      '${_weekdays[index]}, ${_dateFormat.format(day)}',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: isToday ? primary : textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (dayEvents.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Không có sự kiện',
                    style: TextStyle(fontSize: 12.5, color: secondaryText),
                  ),
                ),
              for (final occurrence in dayEvents)
                Padding(
                  key: ValueKey((occurrence.event.id, occurrence.dayOffset)),
                  padding: const EdgeInsets.only(top: 8),
                  child: _eventTile(context, userId, occurrence),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _monthView(List<ScheduleEvent> events) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final first = DateTime(_selectedDay.year, _selectedDay.month);
    final offset = first.weekday - DateTime.monday;
    final dayCount = DateUtils.getDaysInMonth(first.year, first.month);
    final today = DateUtils.dateOnly(DateTime.now());

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 92),
      child: Material(
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: GridView.builder(
          key: ValueKey(first),
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: DateTime.daysPerWeek,
            mainAxisExtent: 48,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemCount: DateTime.daysPerWeek + offset + dayCount,
          itemBuilder: (context, index) {
            if (index < DateTime.daysPerWeek) {
              return Center(
                child: Text(
                  _shortWeekdays[index],
                  semanticsLabel: _weekdays[index],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: secondaryText,
                  ),
                ),
              );
            }
            final number = index - DateTime.daysPerWeek - offset + 1;
            if (number < 1) return const SizedBox.shrink();

            final day = DateTime(first.year, first.month, number);
            final selected = DateUtils.isSameDay(day, _selectedDay);
            final isToday = DateUtils.isSameDay(day, today);
            final hasEvents = events.any((event) => event.occursOn(day));

            return Semantics(
              button: true,
              selected: selected,
              label:
                  'Ngày ${_dateFormat.format(day)}${hasEvents ? ', có sự kiện' : ''}',
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() {
                  _selectedDay = day;
                  _view = _CalendarView.day;
                }),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected
                        ? primary
                        : hasEvents
                        ? primary.withValues(alpha: isDark ? 0.16 : 0.1)
                        : null,
                    borderRadius: BorderRadius.circular(12),
                    border: isToday && !selected
                        ? Border.all(
                            color: primary.withValues(alpha: 0.7),
                            width: 1.2,
                          )
                        : null,
                  ),
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$number',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: selected || hasEvents || isToday
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selected
                                ? primaryOnFill
                                : isToday
                                ? primary
                                : textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (hasEvents)
                          Icon(
                            Icons.circle,
                            size: 5,
                            color: selected ? primaryOnFill : primary,
                          )
                        else
                          const SizedBox(height: 5),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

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
    final periodLabel = _periodLabel;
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
      body: Column(
        children: [
          // View & Period Controller Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                children: [
                  _CalendarViewSegmentedBar(
                    currentView: _view,
                    trackColor: softFill,
                    activeColor: surface,
                    borderColor: borderColor,
                    activeText: textPrimary,
                    inactiveText: secondaryText,
                    isDark: isDark,
                    onSelect: (view) => setState(() => _view = view),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    periodLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: textPrimary,
                    ),
                    semanticsLabel: '${_view.label} $periodLabel',
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: primary,
                          backgroundColor: softFill,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.chevron_left_rounded, size: 18),
                        onPressed: () => _movePeriod(-1),
                        label: Text(
                          '${_view.label} trước',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: primary,
                          backgroundColor: softFill,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: const StadiumBorder(),
                        ),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.chevron_right_rounded, size: 18),
                        onPressed: () => _movePeriod(1),
                        label: Text(
                          '${_view.label} sau',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Calendar Body
          Expanded(
            child: ref
                .watch(provider)
                .when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: primary),
                  ),
                  error: (_, _) => loadError('Không thể tải lịch học.'),
                  data: (result) => result.match(
                    (failure) => loadError(failure.message),
                    (events) {
                      if (_view == _CalendarView.week) {
                        return _weekView(userId, events);
                      }
                      if (_view == _CalendarView.month) {
                        return _monthView(events);
                      }
                      final dayEvents = _occurrencesForDay(
                        events,
                        _selectedDay,
                      );
                      if (dayEvents.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: softFill,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.event_available_outlined,
                                    size: 26,
                                    color: primary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Không có sự kiện trong ngày này.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: dayEvents.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) =>
                            _eventTile(context, userId, dayEvents[index]),
                      );
                    },
                  ),
                ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primary,
        foregroundColor: primaryOnFill,
        elevation: 2,
        shape: const StadiumBorder(),
        onPressed: () async {
          final addEvent = AddScheduleEvent(
            ref.read(scheduleRepositoryProvider),
          );
          final saved = await Navigator.of(context).push<ScheduleEvent>(
            MaterialPageRoute(
              builder: (_) => _EventForm(
                initialDay: _selectedDay,
                reminders: ref.read(scheduleRemindersProvider),
                onSave: (title, start, end, repeat, reminder, metadata) =>
                    addEvent(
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
          if (context.mounted && saved != null) ref.invalidate(provider);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Thêm sự kiện',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _CalendarViewSegmentedBar extends StatelessWidget {
  final _CalendarView currentView;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<_CalendarView> onSelect;

  const _CalendarViewSegmentedBar({
    required this.currentView,
    required this.trackColor,
    required this.activeColor,
    required this.borderColor,
    required this.activeText,
    required this.inactiveText,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        children: _CalendarView.values.map((view) {
          final active = currentView == view;
          return Expanded(
            child: Semantics(
              button: true,
              selected: active,
              label: view.label,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(view),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? activeColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: active
                        ? [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: isDark ? 0.28 : 0.07),
                              blurRadius: 6,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    view.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      color: active ? activeText : inactiveText,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _EventForm extends StatefulWidget {
  const _EventForm({
    required this.onSave,
    required this.reminders,
    this.initialEvent,
    this.initialDay,
  });

  final ScheduleEvent? initialEvent;
  final DateTime? initialDay;
  final ScheduleReminders reminders;
  final Future<Either<Failure, ScheduleEvent>> Function(
    String title,
    DateTime start,
    DateTime end,
    ScheduleRepeat repeat,
    ScheduleReminder reminder,
    ScheduleEventMetadata metadata,
  )
  onSave;

  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  late DateTime _start;
  DateTime? _end;
  ScheduleRepeat _repeat = ScheduleRepeat.none;
  ScheduleReminder _reminder = ScheduleReminder.off;
  String _iconName = const ScheduleEventMetadata().iconName;
  String _colorHex = const ScheduleEventMetadata().colorHex;
  bool _showSchedule = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initialEvent = widget.initialEvent;
    if (initialEvent != null) {
      _title.text = initialEvent.title;
      _start = initialEvent.start.toLocal();
      _end = initialEvent.end?.toLocal();
      _repeat = initialEvent.repeat;
      _reminder = initialEvent.reminder;
      _notes.text = initialEvent.metadata.notes;
      _iconName = initialEvent.metadata.iconName;
      _colorHex = initialEvent.metadata.colorHex;
      return;
    }
    final now = DateTime.now();
    final day = widget.initialDay ?? now;
    _start = DateTime(day.year, day.month, day.day, now.hour, now.minute);
    _end = _start.add(const Duration(hours: 1));
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime current) async {
    final day = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (!mounted || day == null) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null) return null;
    return DateTime(day.year, day.month, day.day, time.hour, time.minute);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final end = _end;
    if (end == null) {
      setState(() => _error = 'Vui lòng chọn giờ kết thúc.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await widget.onSave(
      _title.text,
      _start,
      end,
      _repeat,
      _reminder,
      ScheduleEventMetadata(
        notes: _notes.text,
        colorHex: _colorHex,
        iconName: _iconName,
      ),
    );
    if (!mounted) return;
    await result.match(
      (failure) async => setState(() {
        _saving = false;
        _error = failure.message;
      }),
      (saved) async {
        final warning = await widget.reminders.afterSave(
          saved,
          previous: widget.initialEvent,
        );
        if (!mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop(saved);
        if (warning != null) {
          messenger.showSnackBar(SnackBar(content: Text(warning)));
        }
      },
    );
  }

  void _nextStep() {
    FocusScope.of(context).unfocus();
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Vui lòng nhập tiêu đề.');
      return;
    }
    setState(() {
      _error = null;
      _showSchedule = true;
    });
  }

  void _previousStep() {
    setState(() {
      _error = null;
      _showSchedule = false;
    });
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    required Color fillColor,
    required Color borderColor,
    required Color primary,
    required Color secondaryText,
  }) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: TextStyle(fontSize: 13, color: secondaryText),
      filled: true,
      fillColor: fillColor,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
    );
  }

  List<Widget> _metadataFields({
    required Color surface,
    required Color softFill,
    required Color borderColor,
    required Color primary,
    required Color textPrimary,
    required Color secondaryText,
  }) {
    final icons = {
      ...scheduleEventIcons,
      if (!scheduleEventIcons.containsKey(_iconName))
        _iconName: (
          label: 'Biểu tượng hiện tại',
          icon: scheduleEventIcon(_iconName),
        ),
    };
    final colors = {
      ...scheduleEventColors,
      if (!scheduleEventColors.containsKey(_colorHex))
        _colorHex: 'Màu hiện tại',
    };
    return [
      TextField(
        key: const ValueKey('schedule-event-title'),
        controller: _title,
        enabled: !_saving,
        style: TextStyle(fontSize: 14, color: textPrimary),
        decoration: _fieldDecoration(
          labelText: 'Tiêu đề',
          fillColor: softFill,
          borderColor: borderColor,
          primary: primary,
          secondaryText: secondaryText,
        ),
        textCapitalization: TextCapitalization.sentences,
      ),
      const SizedBox(height: 12),
      TextField(
        key: const ValueKey('schedule-event-notes'),
        controller: _notes,
        enabled: !_saving,
        style: TextStyle(fontSize: 14, color: textPrimary),
        decoration: _fieldDecoration(
          labelText: 'Ghi chú',
          fillColor: softFill,
          borderColor: borderColor,
          primary: primary,
          secondaryText: secondaryText,
        ),
        textCapitalization: TextCapitalization.sentences,
        minLines: 2,
        maxLines: 4,
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: _iconName,
        dropdownColor: surface,
        style: TextStyle(fontSize: 14, color: textPrimary),
        decoration: _fieldDecoration(
          labelText: 'Biểu tượng',
          fillColor: softFill,
          borderColor: borderColor,
          primary: primary,
          secondaryText: secondaryText,
        ),
        items: [
          for (final icon in icons.entries)
            DropdownMenuItem(
              value: icon.key,
              child: _appearanceOption(
                Icon(icon.value.icon, size: 18, color: primary),
                icon.value.label,
                textPrimary,
              ),
            ),
        ],
        onChanged: _saving
            ? null
            : (value) {
                if (value != null) setState(() => _iconName = value);
              },
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: _colorHex,
        dropdownColor: surface,
        style: TextStyle(fontSize: 14, color: textPrimary),
        decoration: _fieldDecoration(
          labelText: 'Màu sắc',
          fillColor: softFill,
          borderColor: borderColor,
          primary: primary,
          secondaryText: secondaryText,
        ),
        items: [
          for (final color in colors.entries)
            DropdownMenuItem(
              value: color.key,
              child: _appearanceOption(
                Icon(
                  Icons.circle,
                  size: 16,
                  color: scheduleEventColor(color.key),
                ),
                color.value,
                textPrimary,
              ),
            ),
        ],
        onChanged: _saving
            ? null
            : (value) {
                if (value != null) setState(() => _colorHex = value);
              },
      ),
    ];
  }

  Widget _appearanceOption(Widget icon, String label, Color textPrimary) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      icon,
      const SizedBox(width: 8),
      Text(label, style: TextStyle(fontSize: 14, color: textPrimary)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final error = _error;
    final end = _end;
    final isAdding = widget.initialEvent == null;

    return PopScope(
      canPop: !_saving && !_showSchedule,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _showSchedule && !_saving) _previousStep();
      },
      child: Scaffold(
        backgroundColor: canvas,
        appBar: AppBar(
          backgroundColor: canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            widget.initialEvent == null ? 'Thêm sự kiện' : 'Sửa sự kiện',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: textPrimary,
            ),
          ),
        ),
        body: ListView(
          key: ValueKey(_showSchedule),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (isAdding) ...[
              Text(
                _showSchedule
                    ? 'Bước 2/2 · Ngày giờ và lời nhắc'
                    : 'Bước 1/2 · Thông tin sự kiện',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _showSchedule ? 1.0 : 0.5,
                  minHeight: 6,
                  backgroundColor: softFill,
                  color: primary,
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (!_showSchedule)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _metadataFields(
                    surface: surface,
                    softFill: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    textPrimary: textPrimary,
                    secondaryText: secondaryText,
                  ),
                ),
              ),
            if (!isAdding || _showSchedule) ...[
              if (!isAdding) const SizedBox(height: 14),
              Material(
                color: surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<ScheduleRepeat>(
                        isExpanded: true,
                        initialValue: _repeat,
                        dropdownColor: surface,
                        style: TextStyle(fontSize: 14, color: textPrimary),
                        decoration: _fieldDecoration(
                          labelText: 'Lặp lại',
                          fillColor: softFill,
                          borderColor: borderColor,
                          primary: primary,
                          secondaryText: secondaryText,
                        ),
                        items: [
                          for (final repeat in ScheduleRepeat.values)
                            DropdownMenuItem(
                              value: repeat,
                              child: Text(repeat.label),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (repeat) {
                                if (repeat != null) {
                                  setState(() => _repeat = repeat);
                                }
                              },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<ScheduleReminder>(
                        isExpanded: true,
                        initialValue: _reminder,
                        dropdownColor: surface,
                        style: TextStyle(fontSize: 14, color: textPrimary),
                        decoration: _fieldDecoration(
                          labelText: 'Nhắc trước',
                          fillColor: softFill,
                          borderColor: borderColor,
                          primary: primary,
                          secondaryText: secondaryText,
                        ),
                        items: [
                          for (final reminder in ScheduleReminder.values)
                            DropdownMenuItem(
                              value: reminder,
                              child: Text(reminder.label),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (reminder) {
                                if (reminder != null) {
                                  setState(() => _reminder = reminder);
                                }
                              },
                      ),
                      if ((widget.initialEvent?.repeat ??
                              ScheduleRepeat.none) !=
                          ScheduleRepeat.none)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: softFill,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: borderColor),
                            ),
                            child: Text(
                              'Thay đổi áp dụng cho cả chuỗi. Form hiển thị ngày giờ của sự kiện gốc.',
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: secondaryText,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Divider(height: 1, thickness: 1, color: dividerColor),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Bắt đầu',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          _dateTimeFormat.format(_start),
                          style: TextStyle(
                            fontSize: 13,
                            color: secondaryText,
                          ),
                        ),
                        trailing: Icon(
                          Icons.edit_calendar_outlined,
                          size: 20,
                          color: primary,
                        ),
                        onTap: _saving
                            ? null
                            : () async {
                                final value = await _pickDateTime(_start);
                                if (mounted && value != null) {
                                  setState(() => _start = value);
                                }
                              },
                      ),
                      Divider(height: 1, thickness: 1, color: dividerColor),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Kết thúc',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          end == null ? 'Chưa có' : _dateTimeFormat.format(end),
                          style: TextStyle(
                            fontSize: 13,
                            color: secondaryText,
                          ),
                        ),
                        trailing: Icon(
                          Icons.edit_calendar_outlined,
                          size: 20,
                          color: primary,
                        ),
                        onTap: _saving
                            ? null
                            : () async {
                                final value = await _pickDateTime(
                                  end ?? _start.add(const Duration(hours: 1)),
                                );
                                if (mounted && value != null) {
                                  setState(() => _end = value);
                                }
                              },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: surface,
            border: Border(top: BorderSide(color: borderColor, width: 0.8)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Semantics(
                      liveRegion: true,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(
                            alpha: isDark ? 0.2 : 0.1,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          error,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    if (_showSchedule) ...[
                      OutlinedButton(
                        onPressed: _saving ? null : _previousStep,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textPrimary,
                          side: BorderSide(color: borderColor),
                          minimumSize: const Size(92, 48),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Quay lại',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: isAdding && !_showSchedule
                          ? FilledButton(
                              onPressed: _nextStep,
                              style: FilledButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: primaryOnFill,
                                minimumSize: const Size.fromHeight(48),
                                shape: const StadiumBorder(),
                              ),
                              child: const Text(
                                'Tiếp tục',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          : FilledButton(
                              onPressed: _saving ? null : _save,
                              style: FilledButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: primaryOnFill,
                                minimumSize: const Size.fromHeight(48),
                                shape: const StadiumBorder(),
                              ),
                              child: Text(
                                _saving ? 'Đang lưu…' : 'Lưu sự kiện',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}